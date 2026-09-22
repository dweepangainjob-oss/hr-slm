"""Minimal, honest training entry point for the configurable HR-SLM.

This validates the environment and performs a tiny smoke train only when a JSONL
file and PyTorch are supplied. It does not claim a production checkpoint.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from models.architecture.hr_slm import HRSLMConfig, HRSLMForCausalLM  # noqa: E402


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset", type=Path, required=True)
    parser.add_argument("--steps", type=int, default=1)
    parser.add_argument("--output", type=Path, default=Path("models/checkpoints/smoke"))
    parser.add_argument("--resume", type=Path)
    parser.add_argument("--gradient-accumulation-steps", type=int, default=1)
    args = parser.parse_args()
    import torch

    records = [json.loads(line) for line in args.dataset.read_text(encoding="utf-8").splitlines() if line.strip()]
    if not records:
        raise ValueError("Dataset is empty")
    config = HRSLMConfig(vocab_size=512, hidden_size=128, num_layers=2, num_attention_heads=4, num_kv_heads=2, intermediate_size=352, max_sequence_length=128)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model = HRSLMForCausalLM(config).to(device)
    optimizer = torch.optim.AdamW(model.parameters(), lr=3e-4)
    if args.resume:
        checkpoint = torch.load(args.resume, map_location="cpu")
        model.load_state_dict(checkpoint["state_dict"])
    texts = ["\n".join(str(message.get("content", "")) for message in record.get("messages", [])) for record in records]
    token_stream = torch.tensor([byte % config.vocab_size for text in texts for byte in text.encode("utf-8")], dtype=torch.long, device=device)
    if token_stream.numel() < 4:
        raise ValueError("Dataset does not contain enough text tokens")
    model.train()
    scaler = torch.amp.GradScaler("cuda", enabled=device.type == "cuda")
    optimizer.zero_grad(set_to_none=True)
    for step in range(args.steps):
        length = min(config.max_sequence_length, token_stream.numel())
        start = int(torch.randint(0, token_stream.numel() - length + 1, (1,)).item())
        input_ids = token_stream[start:start + length].unsqueeze(0)
        with torch.autocast(device_type=device.type, dtype=torch.float16, enabled=device.type == "cuda"):
            logits, _ = model(input_ids)
            loss = torch.nn.functional.cross_entropy(logits[:, :-1].reshape(-1, config.vocab_size), input_ids[:, 1:].reshape(-1))
            scaled_loss = loss / args.gradient_accumulation_steps
        scaler.scale(scaled_loss).backward()
        if (step + 1) % args.gradient_accumulation_steps == 0 or step == args.steps - 1:
            scaler.unscale_(optimizer)
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            scaler.step(optimizer)
            scaler.update()
            optimizer.zero_grad(set_to_none=True)
    args.output.mkdir(parents=True, exist_ok=True)
    checkpoint_path = args.output / "model.pt"
    torch.save({"config": config.__dict__, "state_dict": model.state_dict(), "loss": float(loss.detach()), "device": str(device), "steps": args.steps}, checkpoint_path)
    print(json.dumps({"status": "completed", "records": len(records), "steps": args.steps, "device": str(device), "loss": float(loss.detach()), "checkpoint": str(checkpoint_path)}))


if __name__ == "__main__":
    main()
