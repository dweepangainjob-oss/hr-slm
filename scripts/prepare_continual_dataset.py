"""Validate, deduplicate, and stage generated samples for human approval."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, default=Path("models/datasets/inbox/generated.jsonl"))
    parser.add_argument("--output", type=Path, default=Path("models/datasets/validated/continual.jsonl"))
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    seen: set[str] = set()
    accepted = rejected = 0
    with args.output.open("w", encoding="utf-8") as output:
        for line in args.input.read_text(encoding="utf-8").splitlines():
            try:
                sample = json.loads(line)
                messages = sample["messages"]
                if sample["category"] not in {"hr", "policy", "tool_calling", "recruitment", "safety"} or len(messages) < 2:
                    raise ValueError("invalid category or messages")
                digest = hashlib.sha256(json.dumps(sample, sort_keys=True).encode()).hexdigest()
                if digest in seen:
                    continue
                seen.add(digest)
                output.write(json.dumps({"id": digest, **sample}, ensure_ascii=True) + "\n")
                accepted += 1
            except (ValueError, KeyError, json.JSONDecodeError):
                rejected += 1
    print(json.dumps({"status": "validated", "accepted": accepted, "rejected": rejected, "output": str(args.output), "next_step": "human review and copy approved lines to models/datasets/approved"}))


if __name__ == "__main__":
    main()
