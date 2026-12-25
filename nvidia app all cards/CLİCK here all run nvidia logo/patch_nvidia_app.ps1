<#
.SYNOPSIS
  Unlocks NVIDIA App pages (Home, Graphics, System) on legacy/unsupported GPUs
  and older drivers by bypassing the frontend minimum-driver UI gate.

.DESCRIPTION
  Must be run as Administrator.
  Creates .backup files before editing (existing backups are never overwritten).
  Automatically detects hashed bundle filenames (main.*.js, 427.*.js).

.PARAMETER SkipAutoTuningUi
  Only apply the main minimum-driver bypass (skip Automatic Tuning UI unlocks).
#>
param(
    [switch]$SkipAutoTuningUi
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[!] Administrator privileges are required." -ForegroundColor Red
    Write-Host "    Right-click PowerShell -> 'Run as administrator', then run this script again." -ForegroundColor Yellow
    exit 1
}

$wwwDir = Join-Path $env:ProgramFiles "NVIDIA Corporation\NVIDIA app\www"
if (-not (Test-Path $wwwDir)) {
    throw "NVIDIA App www directory not found: $wwwDir"
}

$running = Get-Process -Name "NVIDIA App","NVIDIA Overlay","NVIDIA Notification" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[*] Closing running NVIDIA App processes..." -ForegroundColor Yellow
    $running | Stop-Process -Force
    Start-Sleep -Seconds 2
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$jsFiles = Get-ChildItem -Path $wwwDir -Filter "*.js" -File | Where-Object { $_.Name -notlike "*.backup" }

function Backup-And-Save {
    param(
        [string]$FilePath,
        [string]$NewContent
    )
    $backupPath = "$FilePath.backup"
    if (-not (Test-Path $backupPath)) {
        Copy-Item -Path $FilePath -Destination $backupPath -Force
        Write-Host "    [+] Backup created: $(Split-Path $backupPath -Leaf)" -ForegroundColor Green
    } else {
        Write-Host "    [=] Existing backup preserved: $(Split-Path $backupPath -Leaf)" -ForegroundColor Cyan
    }
    $beforeHash = (Get-FileHash $FilePath -Algorithm SHA256).Hash
    [System.IO.File]::WriteAllText($FilePath, $NewContent, $utf8NoBom)
    $afterHash = (Get-FileHash $FilePath -Algorithm SHA256).Hash
    Write-Host "    [*] SHA-256 before: $beforeHash"
    Write-Host "    [*] SHA-256 after : $afterHash"
}

$mainPatched = $false
$autoTunePatched = $false

foreach ($file in $jsFiles) {
    $content = [System.IO.File]::ReadAllText($file.FullName, $utf8NoBom)
    $modified = $false

    # 1. Bypass minimum-driver UI gate (unlocks Home, Graphics, System)
    if ($content -match 'isMinimumDriverInstalled:[^,}]+') {
        $old = 'isMinimumDriverInstalled:ce?.DriverVersion>=ce?.MinimumDriverVersion'
        if ($content.Contains($old)) {
            $content = $content.Replace($old, 'isMinimumDriverInstalled:!0')
            $modified = $true
            $mainPatched = $true
            Write-Host "[+] Applied minimum-driver bypass in $($file.Name)" -ForegroundColor Green
        } elseif ($content -match 'isMinimumDriverInstalled:!0') {
            $mainPatched = $true
            Write-Host "[=] Minimum-driver bypass already applied in $($file.Name)" -ForegroundColor Cyan
        } else {
            $updated = [regex]::Replace($content, 'isMinimumDriverInstalled:([a-zA-Z0-9_$.?]+>=[a-zA-Z0-9_$.?]+)', 'isMinimumDriverInstalled:!0')
            if ($updated -ne $content) {
                $content = $updated
                $modified = $true
                $mainPatched = $true
                Write-Host "[+] Applied generic minimum-driver bypass in $($file.Name)" -ForegroundColor Green
            }
        }
    }

    # 2. Optional: Unlock Automatic Tuning UI and remove stuck "Fetching..." spinner
    if (-not $SkipAutoTuningUi) {
        $oldAuto1 = 'this.isAutoTuneSupported=e,this.getAutoTuneIsInprogress=!1'
        $newAuto1 = 'this.isAutoTuneSupported=!0,this.getAutoTuneIsInprogress=!1'
        if ($content.Contains($oldAuto1)) {
            $content = $content.Replace($oldAuto1, $newAuto1)
            $modified = $true
            $autoTunePatched = $true
            Write-Host "[+] Unlocked Automatic Tuning UI in $($file.Name)" -ForegroundColor Green
        }

        $oldAuto2 = 'listenForAutoTuneToggleState(){this.perfTuningService.getAutoTuneToggleState()'
        $newAuto2 = 'listenForAutoTuneToggleState(){this.autoTunerToggleState=!1,this.perfTuningService.getAutoTuneToggleState()'
        if ($content.Contains($oldAuto2)) {
            $content = $content.Replace($oldAuto2, $newAuto2)
            $modified = $true
            Write-Host "[+] Initialized autoTunerToggleState in $($file.Name)" -ForegroundColor Green
        }

        $oldAuto3 = 'this.convertedCompletionTime="",this.isScanResultInProgress=!0'
        $newAuto3 = 'this.convertedCompletionTime="",this.isScanResultInProgress=!1'
        if ($content.Contains($oldAuto3)) {
            $content = $content.Replace($oldAuto3, $newAuto3)
            $modified = $true
            Write-Host "[+] Fixed stuck 'Fetching...' spinner in $($file.Name)" -ForegroundColor Green
        }
    }

    if ($modified) {
        Backup-And-Save -FilePath $file.FullName -NewContent $content
    }
}

Write-Host ""
if ($mainPatched) {
    Write-Host "[DONE] NVIDIA App patch finished. Open NVIDIA App to test." -ForegroundColor Green
} else {
    Write-Host "[!] Could not find the minimum-driver check. Your NVIDIA App version may use a different bundle layout." -ForegroundColor Yellow
}
if (-not $SkipAutoTuningUi -and -not $autoTunePatched) {
    Write-Host "[i] Automatic Tuning target was not modified (already patched or different version)." -ForegroundColor Cyan
}
Write-Host "    To restore original files anytime, run: .\restore_nvidia_app.ps1"
