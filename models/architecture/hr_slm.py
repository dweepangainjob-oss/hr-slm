"""Configurable decoder-only HR-SLM architecture.

Requires PyTorch for execution. The repository keeps architecture independent from
serving providers so Ollama and the native runtime remain adapters.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

try:
    import torch
    from torch import Tensor, nn
except ImportError as error:  # pragma: no cover - exercised only without ML extras
    torch = None
    Tensor = object
    nn = None
    _TORCH_ERROR = error


@dataclass(frozen=True)
class HRSLMConfig:
    vocab_size: int = 32000
    hidden_size: int = 512
    num_layers: int = 8
    num_attention_heads: int = 8
    num_kv_heads: int = 4
    intermediate_size: int = 1408
    max_sequence_length: int = 4096
    rope_theta: float = 10000.0
    dropout: float = 0.0


def _require_torch() -> None:
    if torch is None:
        raise RuntimeError("PyTorch is required for HR-SLM execution. Install the platform-specific PyTorch build first.") from _TORCH_ERROR


if nn is not None:
    def _rotate_half(hidden_states: Tensor) -> Tensor:
        first, second = hidden_states.chunk(2, dim=-1)
        return torch.cat((-second, first), dim=-1)

    def _apply_rope(hidden_states: Tensor, positions: Tensor, theta: float) -> Tensor:
        dimension = hidden_states.size(-1)
        inverse_frequency = 1.0 / (theta ** (torch.arange(0, dimension, 2, device=hidden_states.device, dtype=hidden_states.dtype) / dimension))
        frequencies = torch.einsum("i,j->ij", positions.to(hidden_states.dtype), inverse_frequency)
        angles = torch.cat((frequencies, frequencies), dim=-1)[None, None, :, :]
        return (hidden_states * angles.cos()) + (_rotate_half(hidden_states) * angles.sin())

    class RMSNorm(nn.Module):
        def __init__(self, hidden_size: int, eps: float = 1e-6) -> None:
            super().__init__()
            self.weight = nn.Parameter(torch.ones(hidden_size))
            self.eps = eps

        def forward(self, hidden_states: Tensor) -> Tensor:
            variance = hidden_states.pow(2).mean(-1, keepdim=True)
            return hidden_states * torch.rsqrt(variance + self.eps) * self.weight

    class SwiGLU(nn.Module):
        def __init__(self, config: HRSLMConfig) -> None:
            super().__init__()
            self.gate = nn.Linear(config.hidden_size, config.intermediate_size, bias=False)
            self.up = nn.Linear(config.hidden_size, config.intermediate_size, bias=False)
            self.down = nn.Linear(config.intermediate_size, config.hidden_size, bias=False)

        def forward(self, hidden_states: Tensor) -> Tensor:
            return self.down(nn.functional.silu(self.gate(hidden_states)) * self.up(hidden_states))

    class GroupedQueryAttention(nn.Module):
        def __init__(self, config: HRSLMConfig) -> None:
            super().__init__()
            if config.num_attention_heads % config.num_kv_heads != 0:
                raise ValueError("num_attention_heads must be divisible by num_kv_heads")
            self.heads = config.num_attention_heads
            self.kv_heads = config.num_kv_heads
            self.head_dim = config.hidden_size // config.num_attention_heads
            self.rope_theta = config.rope_theta
            self.q = nn.Linear(config.hidden_size, config.hidden_size, bias=False)
            self.k = nn.Linear(config.hidden_size, self.kv_heads * self.head_dim, bias=False)
            self.v = nn.Linear(config.hidden_size, self.kv_heads * self.head_dim, bias=False)
            self.out = nn.Linear(config.hidden_size, config.hidden_size, bias=False)
            self.register_buffer("causal", torch.triu(torch.ones(config.max_sequence_length, config.max_sequence_length, dtype=torch.bool), diagonal=1), persistent=False)

        def forward(self, hidden_states: Tensor, past_key_value: tuple[Tensor, Tensor] | None = None) -> tuple[Tensor, tuple[Tensor, Tensor]]:
            batch, length, _ = hidden_states.shape
            query = self.q(hidden_states).view(batch, length, self.heads, self.head_dim).transpose(1, 2)
            key = self.k(hidden_states).view(batch, length, self.kv_heads, self.head_dim).transpose(1, 2)
            value = self.v(hidden_states).view(batch, length, self.kv_heads, self.head_dim).transpose(1, 2)
            positions = torch.arange(length, device=hidden_states.device)
            query = _apply_rope(query, positions, self.rope_theta)
            key = _apply_rope(key, positions, self.rope_theta)
            if past_key_value is not None:
                key = torch.cat((past_key_value[0], key), dim=2)
                value = torch.cat((past_key_value[1], value), dim=2)
            repeats = self.heads // self.kv_heads
            key = key.repeat_interleave(repeats, dim=1)
            value = value.repeat_interleave(repeats, dim=1)
            scores = (query @ key.transpose(-2, -1)) / math.sqrt(self.head_dim)
            scores = scores.masked_fill(self.causal[:length, :key.size(2)], torch.finfo(scores.dtype).min)
            output = (scores.softmax(dim=-1) @ value).transpose(1, 2).contiguous().view(batch, length, -1)
            return self.out(output), (key[:, ::repeats], value[:, ::repeats])

    class TransformerBlock(nn.Module):
        def __init__(self, config: HRSLMConfig) -> None:
            super().__init__()
            self.attention_norm = RMSNorm(config.hidden_size)
            self.attention = GroupedQueryAttention(config)
            self.ffn_norm = RMSNorm(config.hidden_size)
            self.ffn = SwiGLU(config)

        def forward(self, hidden_states: Tensor, past_key_value: tuple[Tensor, Tensor] | None = None) -> tuple[Tensor, tuple[Tensor, Tensor]]:
            attention, cache = self.attention(self.attention_norm(hidden_states), past_key_value)
            hidden_states = hidden_states + attention
            return hidden_states + self.ffn(self.ffn_norm(hidden_states)), cache

    class HRSLMForCausalLM(nn.Module):
        def __init__(self, config: HRSLMConfig) -> None:
            super().__init__()
            self.config = config
            self.embedding = nn.Embedding(config.vocab_size, config.hidden_size)
            self.blocks = nn.ModuleList([TransformerBlock(config) for _ in range(config.num_layers)])
            self.norm = RMSNorm(config.hidden_size)
            self.lm_head = nn.Linear(config.hidden_size, config.vocab_size, bias=False)
            self.lm_head.weight = self.embedding.weight

        def forward(self, input_ids: Tensor, past_key_values: list[tuple[Tensor, Tensor] | None] | None = None) -> tuple[Tensor, list[tuple[Tensor, Tensor]]]:
            hidden_states = self.embedding(input_ids)
            caches = []
            for index, block in enumerate(self.blocks):
                past = past_key_values[index] if past_key_values else None
                hidden_states, cache = block(hidden_states, past)
                caches.append(cache)
            return self.lm_head(self.norm(hidden_states)), caches
else:
    class HRSLMForCausalLM:  # type: ignore[no-redef]
        def __init__(self, config: HRSLMConfig) -> None:
            _require_torch()
