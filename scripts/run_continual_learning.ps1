param(
  [int]$Steps = 100,
  [string]$Dataset = "models/datasets/approved/continual.jsonl",
  [string]$Output = "models/checkpoints/continual-$(Get-Date -Format yyyyMMdd-HHmmss)",
  [string]$Resume = ""
)
$ErrorActionPreference = "Stop"

if (-not (Test-Path $Dataset)) { throw "Approved dataset not found: $Dataset" }
$lines = @(Get-Content $Dataset | Where-Object { $_.Trim() })
if ($lines.Count -lt 128) { throw "Continual-learning run requires at least 128 human-approved samples; found $($lines.Count)." }

Write-Host "Starting supervised continual-learning run with $($lines.Count) approved samples."
$resumeArgs = @()
if ($Resume) { $resumeArgs = @('--resume', $Resume) }
python models/training/train.py --dataset $Dataset --steps $Steps --output $Output @resumeArgs
if ($LASTEXITCODE -ne 0) { throw "Training failed; checkpoint was not promoted." }
Write-Host "Checkpoint written to $Output. Evaluate and manually promote it after regression tests."
