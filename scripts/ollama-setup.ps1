$ErrorActionPreference = 'Stop'

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    Write-Host 'Installing Ollama with winget...'
    winget install --id Ollama.Ollama --accept-package-agreements --accept-source-agreements
  } else {
    throw 'Ollama is not installed and winget is unavailable. Install Ollama from https://ollama.com/download/windows, then rerun this script.'
  }
}

$env:OLLAMA_HOST = if ($env:OLLAMA_HOST) { $env:OLLAMA_HOST } else { 'http://127.0.0.1:11434' }
$model = if ($env:MODEL_NAME) { $env:MODEL_NAME } else { 'llama3.2:3b' }
Write-Host "Pulling development model $model..."
ollama pull $model
Write-Host "Ollama is ready at $env:OLLAMA_HOST"
Write-Host 'Note: Ollama serves and evaluates models; it does not train the custom HR-SLM.'
