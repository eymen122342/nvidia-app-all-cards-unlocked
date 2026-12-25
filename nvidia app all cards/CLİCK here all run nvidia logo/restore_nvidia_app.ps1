<#
.SYNOPSIS
  Restores original NVIDIA App JS files from .backup copies.
  Must be run as Administrator.
#>
$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[!] Administrator privileges are required." -ForegroundColor Red
    exit 1
}

$wwwDir = Join-Path $env:ProgramFiles "NVIDIA Corporation\NVIDIA app\www"
if (-not (Test-Path $wwwDir)) {
    throw "NVIDIA App www directory not found: $wwwDir"
}

$backups = Get-ChildItem -Path $wwwDir -Filter "*.js.backup" -File
if (-not $backups) {
    Write-Host "[i] No .js.backup files found in $wwwDir" -ForegroundColor Yellow
    exit 0
}

$running = Get-Process -Name "NVIDIA App","NVIDIA Overlay","NVIDIA Notification" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[*] Closing running NVIDIA App processes..." -ForegroundColor Yellow
    $running | Stop-Process -Force
    Start-Sleep -Seconds 2
}

foreach ($backup in $backups) {
    $target = $backup.FullName -replace '\.backup$', ''
    Copy-Item -Path $backup.FullName -Destination $target -Force
    $hash = (Get-FileHash $target -Algorithm SHA256).Hash
    Write-Host "[+] Restored: $(Split-Path $target -Leaf) (SHA-256: $hash)" -ForegroundColor Green
}

Write-Host "[DONE] Original NVIDIA App files restored." -ForegroundColor Green
