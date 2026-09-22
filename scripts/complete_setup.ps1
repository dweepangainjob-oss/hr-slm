# complete_setup.ps1
# Requires Administrator privileges to configure toolchains, enable Developer Mode, and verify compilers

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Requesting Administrator privileges..." -ForegroundColor Yellow
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host " HR-SLM - LLVM, MLIR & CUDA Setup and Verification" -ForegroundColor Cyan
Write-Host "====================================================" -ForegroundColor Cyan

# Step 1: Enable Developer Mode (Allows unsigned dev binaries like mlir-opt under Smart App Control)
Write-Host "`n[1/4] Configuring Developer Mode..." -ForegroundColor Green
try {
    $devKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock"
    if (-not (Test-Path $devKey)) {
        New-Item -Path $devKey -Force | Out-Null
    }
    Set-ItemProperty -Path $devKey -Name "AllowDevelopmentWithoutDevLicense" -Value 1 -Type DWord
    Write-Host "  Developer Mode registry flag set to enabled." -ForegroundColor Green
} catch {
    Write-Host "  Could not set Developer Mode registry: $_" -ForegroundColor Yellow
}

# Step 2: Ensure MLIR is in C:\Program Files\LLVM
Write-Host "`n[2/4] Verifying MLIR binaries in C:\Program Files\LLVM..." -ForegroundColor Green
$mlirSource = "C:\tools\mlir"
$llvmDest = "C:\Program Files\LLVM"

if (Test-Path "$mlirSource\bin\mlir-opt.exe") {
    Copy-Item -Path "$mlirSource\*" -Destination "$llvmDest\" -Recurse -Force
    Get-ChildItem "$llvmDest\bin" -Filter "*mlir*" | Unblock-File
    Write-Host "  MLIR binaries merged and unblocked in $llvmDest\bin." -ForegroundColor Green
} elseif (Test-Path "$llvmDest\bin\mlir-opt.exe") {
    Get-ChildItem "$llvmDest\bin" -Filter "*mlir*" | Unblock-File
    Write-Host "  MLIR already present in $llvmDest\bin." -ForegroundColor Green
}

# Step 3: Verify CUDA installation
Write-Host "`n[3/4] Verifying CUDA Toolkit..." -ForegroundColor Green
$cudaDirs = Get-ChildItem "C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA" -ErrorAction SilentlyContinue | Sort-Object Name -Descending
if ($cudaDirs) {
    $cudaPath = $cudaDirs[0].FullName
    Write-Host "  CUDA Toolkit located at: $cudaPath" -ForegroundColor Green
} else {
    $cudaInstaller = "C:\tools\cuda_installer.exe"
    if (Test-Path $cudaInstaller) {
        Write-Host "  Running CUDA installer. This takes approximately 3-5 minutes..." -ForegroundColor Yellow
        $cudaProc = Start-Process -FilePath $cudaInstaller -ArgumentList "-s" -Wait -PassThru
        Write-Host "  CUDA installer finished with exit code: $($cudaProc.ExitCode)" -ForegroundColor Green
        $cudaDirs = Get-ChildItem "C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA" -ErrorAction SilentlyContinue | Sort-Object Name -Descending
        $cudaPath = $cudaDirs[0].FullName
    }
}

# Step 4: Refresh System & User Environment Variables
Write-Host "`n[4/4] Updating PATH..." -ForegroundColor Green
$systemPath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
$pathsToAdd = @(
    "C:\Program Files\LLVM\bin",
    "$cudaPath\bin",
    "$cudaPath\libnvvp"
)

$modified = $false
foreach ($p in $pathsToAdd) {
    if (Test-Path $p) {
        if ($systemPath -notlike "*$p*") {
            $systemPath = "$systemPath;$p"
            $modified = $true
            Write-Host "  Added to Machine PATH: $p" -ForegroundColor Cyan
        }
    }
}

if ($modified) {
    [System.Environment]::SetEnvironmentVariable("Path", $systemPath, "Machine")
}

if ($cudaPath -and (Test-Path $cudaPath)) {
    [System.Environment]::SetEnvironmentVariable("CUDA_PATH", $cudaPath, "Machine")
    Write-Host "  CUDA_PATH = $cudaPath" -ForegroundColor Cyan
}

# Reload environment in current session
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")

Write-Host "`n====================================================" -ForegroundColor Cyan
Write-Host " Verification Summary" -ForegroundColor Cyan
Write-Host "====================================================" -ForegroundColor Cyan

Write-Host "`n[1] clang:" -ForegroundColor Green
try {
    & "C:\Program Files\LLVM\bin\clang.exe" --version
} catch {
    Write-Host "  clang error: $_" -ForegroundColor Red
}

Write-Host "`n[2] nvcc:" -ForegroundColor Green
try {
    & "$cudaPath\bin\nvcc.exe" --version
} catch {
    Write-Host "  nvcc error: $_" -ForegroundColor Red
}

Write-Host "`n[3] mlir-opt:" -ForegroundColor Green
try {
    & "C:\Program Files\LLVM\bin\mlir-opt.exe" --version
} catch {
    Write-Host "  mlir-opt error: $_" -ForegroundColor Yellow
    Write-Host "`n  Note: If Smart App Control is blocking mlir-opt.exe:" -ForegroundColor Yellow
    Write-Host "  Open Windows Settings -> Privacy & security -> Windows Security -> App & browser control" -ForegroundColor White
    Write-Host "  -> Smart App Control settings -> Select 'Off' (or enable Developer Mode under System -> For developers)." -ForegroundColor White
}

Write-Host "`n====================================================" -ForegroundColor Cyan
Write-Host " Setup complete. Press Enter to exit." -ForegroundColor Cyan
Read-Host
