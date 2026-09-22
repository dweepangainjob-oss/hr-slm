$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$gatewayPort = "8085"
$webPort = "3001"
$gatewayUrl = "http://localhost:$gatewayPort"
$webUrl = "http://localhost:$webPort"

New-Item -ItemType Directory -Path (Join-Path $repoRoot "logs") -Force | Out-Null

function Stop-LocalPortProcess {
    param([int[]]$Ports)
    foreach ($port in $Ports) {
        try {
            $processes = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique
            foreach ($pid in $processes) {
                if ($pid -and $pid -ne 0) {
                    Stop-Process -Id $pid -Force -ErrorAction SilentlyContinue
                }
            }
        } catch {
            # Ignore ports that are already free.
        }
    }
}

function Wait-ForHttp {
    param(
        [string]$Url,
        [string]$Name,
        [int]$TimeoutSeconds = 60
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        try {
            $response = Invoke-WebRequest -UseBasicParsing -Uri $Url -TimeoutSec 5 -ErrorAction Stop
            if ($response.StatusCode -ge 200 -and $response.StatusCode -lt 400) {
                Write-Host "[$Name] ready at $Url"
                return
            }
        } catch {
            Start-Sleep -Seconds 1
        }
    }

    throw "[$Name] failed to become ready at $Url within $TimeoutSeconds seconds."
}

Write-Host "Starting HR-SLM local stack..."
Stop-LocalPortProcess -Ports @(8085, 3001)

$gatewayCommand = @(
    "-NoProfile",
    "-ExecutionPolicy",
    "Bypass",
    "-Command",
    "Set-Location '$repoRoot'; `$env:PORT='8085'; `$env:MODEL_PROVIDER='hybrid'; `$env:MODEL_NAME='qwen2.5:7b-instruct'; `$env:OLLAMA_BASE_URL='http://localhost:11434'; node apps/api-gateway/server.mjs"
)
$webCommand = @(
    "-NoProfile",
    "-ExecutionPolicy",
    "Bypass",
    "-Command",
    "Set-Location '$repoRoot/apps/web'; `$env:NEXT_PUBLIC_API_URL='http://localhost:8085'; `$env:PORT='3001'; npx next dev -p 3001"
)

$gatewayOut = Join-Path $repoRoot "logs\gateway-out.log"
$gatewayErr = Join-Path $repoRoot "logs\gateway-err.log"
$webOut = Join-Path $repoRoot "logs\web-out.log"
$webErr = Join-Path $repoRoot "logs\web-err.log"

Start-Process powershell -ArgumentList $gatewayCommand -WorkingDirectory $repoRoot -RedirectStandardOutput $gatewayOut -RedirectStandardError $gatewayErr -WindowStyle Hidden | Out-Null
Start-Process powershell -ArgumentList $webCommand -WorkingDirectory $repoRoot -RedirectStandardOutput $webOut -RedirectStandardError $webErr -WindowStyle Hidden | Out-Null

Wait-ForHttp -Url $gatewayUrl/health -Name "API Gateway" -TimeoutSeconds 60
Wait-ForHttp -Url $webUrl/assistant -Name "Web App" -TimeoutSeconds 90

Write-Host ""
Write-Host "HR-SLM local stack is running."
Write-Host "API Gateway: $gatewayUrl"
Write-Host "Web App: $webUrl"
Write-Host "Logs: $repoRoot\logs"
Write-Host ""
Write-Host "Use Ctrl+C in the launcher window to stop the project."
