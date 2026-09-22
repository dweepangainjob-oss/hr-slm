param([string]$MlirOpt = "mlir-opt")
$ErrorActionPreference = "Stop"
$mlirInput = Join-Path $PSScriptRoot "..\compiler\mlir\sample.mlir"
if (Get-Command $MlirOpt -ErrorAction SilentlyContinue) {
	try { & $MlirOpt $mlirInput --allow-unregistered-dialect --verify-diagnostics | Out-Null } catch { $LASTEXITCODE = 1 }
} else { $LASTEXITCODE = 1 }
if ($LASTEXITCODE -ne 0) {
	$wslInput = "/mnt/" + ($mlirInput.Substring(0, 1).ToLower()) + $mlirInput.Substring(2).Replace('\', '/')
	wsl -d Ubuntu -- bash -lc "/usr/lib/llvm-22/bin/mlir-opt '$wslInput' --allow-unregistered-dialect --verify-diagnostics >/dev/null"
}
if ($LASTEXITCODE -ne 0) { throw "MLIR verification failed" }
Write-Host "MLIR sample verified"
