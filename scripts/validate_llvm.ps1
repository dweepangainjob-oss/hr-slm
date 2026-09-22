$ErrorActionPreference = "Stop"
$inputPath = "/mnt/d/HR-SLM/hr-slm/compiler/llvm/sample.ll"
wsl -d Ubuntu -- bash -lc "/usr/lib/llvm-22/bin/llvm-as $inputPath -o /tmp/hrslm.bc && /usr/lib/llvm-22/bin/llc /tmp/hrslm.bc -o /tmp/hrslm.s"
if ($LASTEXITCODE -ne 0) { throw "LLVM assembly/code generation failed" }
Write-Host "LLVM sample assembled and lowered"
