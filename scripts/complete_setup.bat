@echo off
title HR-SLM - LLVM, MLIR and CUDA Setup
echo ====================================================
echo  Launching Administrator Setup for MLIR and CUDA
echo ====================================================
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0complete_setup.ps1"
pause
