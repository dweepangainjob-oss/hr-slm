"""Generate quarantined HR-SLM examples with an Ollama teacher.

Generated content is untrusted until validation and human approval. No live HR
records are sent: the prompt requires synthetic, fictional examples only.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from urllib.request import Request, urlopen

SCHEMA = {"messages": list, "category": str}


def ask_ollama(base_url: str, model: str, category: str) -> dict:
    prompt = f"""Generate one synthetic HR training example for category {category}.
Use fictional names and values only. Never include real personal data.
Return JSON only with this shape: {{\"messages\":[{{\"role\":\"user\",\"content\":\"...\"}},{{\"role\":\"assistant\",\"content\":\"...\"}}],\"category\":\"{category}\"}}.
The assistant must use authoritative tools for employee facts, deterministic policy rules for calculations, and must refuse unauthorized requests."""
    body = json.dumps({"model": model, "prompt": prompt, "stream": False, "format": "json", "options": {"temperature": 0.2}}).encode()
    request = Request(f"{base_url.rstrip('/')}/api/generate", data=body, headers={"content-type": "application/json"})
    with urlopen(request, timeout=int(os.getenv("OLLAMA_REQUEST_TIMEOUT", "300"))) as response:
        payload = json.loads(response.read())
    return json.loads(payload["response"])


def validate(sample: dict, max_chars: int) -> None:
    if set(sample) != set(SCHEMA):
        raise ValueError("sample must contain exactly messages and category")
    if not isinstance(sample["messages"], list) or len(sample["messages"]) < 2:
        raise ValueError("messages must contain a user and assistant turn")
    if any(not isinstance(item, dict) or item.get("role") not in {"user", "assistant"} or not isinstance(item.get("content"), str) for item in sample["messages"]):
        raise ValueError("invalid message shape")
    if sum(len(item["content"]) for item in sample["messages"]) > max_chars:
        raise ValueError("sample exceeds maximum length")
    text = json.dumps(sample).lower()
    if any(marker in text for marker in ["password", "secret key", "social security number"]):
        raise ValueError("possible sensitive data marker")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument("--category", default="policy")
    parser.add_argument("--model", default="qwen2.5:7b-instruct")
    parser.add_argument("--ollama-url", default="http://localhost:11434")
    parser.add_argument("--output", type=Path, default=Path("models/datasets/inbox/generated.jsonl"))
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    written = 0
    with args.output.open("a", encoding="utf-8") as handle:
        for _ in range(args.count):
            sample = ask_ollama(args.ollama_url, args.model, args.category)
            validate(sample, 12000)
            handle.write(json.dumps(sample, ensure_ascii=True) + "\n")
            written += 1
    print(json.dumps({"status": "quarantined", "samples": written, "output": str(args.output), "requires_human_approval": True}))


if __name__ == "__main__":
    main()
