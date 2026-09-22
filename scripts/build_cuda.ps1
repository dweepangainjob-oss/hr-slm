param(
  [string]$CudaRoot = $env:CUDA_PATH,
  [int]$Architecture = 75
)
$ErrorActionPreference = "Stop"
if (-not $CudaRoot) { $CudaRoot = "C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v13.4" }
if (-not (Test-Path "$CudaRoot\bin\nvcc.exe")) { throw "nvcc not found under $CudaRoot" }
$env:CUDA_PATH = $CudaRoot
$env:CudaToolkitDir = $CudaRoot
$build = Join-Path $PSScriptRoot "..\inference\cuda\build"
Remove-Item -Recurse -Force $build -ErrorAction SilentlyContinue
cmake -S (Join-Path $PSScriptRoot "..\inference\cuda") -B $build -G "Visual Studio 18 2026" "-DCMAKE_CUDA_COMPILER=$CudaRoot\bin\nvcc.exe" "-DCMAKE_CUDA_ARCHITECTURES=$Architecture"
if ($LASTEXITCODE -ne 0) { throw "CUDA CMake configuration failed" }
cmake --build $build --config Release
if ($LASTEXITCODE -ne 0) { throw "CUDA build failed" }
Write-Host "CUDA kernel build completed for sm_$Architecture"
