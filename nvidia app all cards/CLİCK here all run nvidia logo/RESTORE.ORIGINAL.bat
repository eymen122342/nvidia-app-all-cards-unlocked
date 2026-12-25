@echo off
title NVIDIA App All Cards - Restore Original Files
setlocal

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore_nvidia_app.ps1"

echo.
echo Press any key to exit...
pause >nul
