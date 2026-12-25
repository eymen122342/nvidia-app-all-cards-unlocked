@echo off
title NVIDIA App All Cards - Auto Installer & Patcher
setlocal

:: Auto-elevate to Administrator
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================================
echo   NVIDIA App All Cards - Automatic Installer ^& Patcher
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0auto_setup.ps1"

echo.
echo Press any key to exit...
pause >nul
