#!/usr/bin/env bash
set -euo pipefail

if ! command -v ollama >/dev/null 2>&1; then
  curl -fsSL https://ollama.com/install.sh | sh
fi
MODEL_NAME="${MODEL_NAME:-llama3.2:3b}"
ollama pull "$MODEL_NAME"
echo "Ollama is ready. It serves and evaluates models; it does not train the custom HR-SLM."
