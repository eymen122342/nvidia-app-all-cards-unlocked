<#
.SYNOPSIS
  All-in-one installer & patcher for NVIDIA App on legacy/unsupported GPUs.
  Called by CLICK.HERE.ALL.RUN.bat (runs elevated).
#>
$ErrorActionPreference = 'Stop'

$scriptDir = $PSScriptRoot
$nvAppDir  = Join-Path $env:ProgramFiles "NVIDIA Corporation\NVIDIA app"
$nvAppWww  = Join-Path $nvAppDir "www"
$patchScript = Join-Path $scriptDir "patch_nvidia_app.ps1"

function Find-7Zip {
    $candidates = @(
        (Join-Path $scriptDir "7z.exe"),
        (Join-Path $env:ProgramFiles "7-Zip\7z.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "7-Zip\7z.exe"),
        (Join-Path $env:ProgramFiles "NVIDIA Corporation\NVIDIA GeForce Experience\7z.exe"),
        (Join-Path $env:ProgramFiles "NVIDIA Corporation\NVIDIA app\7z.exe")
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Find-NvAppInstaller {
    $searchDirs = @(
        $scriptDir,
        (Join-Path $env:USERPROFILE "Downloads"),
        $env:TEMP
    )
    foreach ($d in $searchDirs) {
        if (Test-Path $d) {
            $found = Get-ChildItem -Path $d -Filter "NVIDIA_app*.exe" -File -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($found) { return $found.FullName }
        }
    }
    return $null
}

# Step 1: Check if NVIDIA App is already installed
if (Test-Path $nvAppWww) {
    Write-Host "[+] NVIDIA App is already installed." -ForegroundColor Green
} else {
    Write-Host "[*] NVIDIA App is not installed yet." -ForegroundColor Cyan
    $installer = Find-NvAppInstaller

    if (-not $installer) {
        Write-Host ""
        Write-Host "[!] NVIDIA_app*.exe installer not found in this folder or Downloads." -ForegroundColor Yellow
        Write-Host "    Opening the official NVIDIA App download page..." -ForegroundColor Cyan
        Start-Process "https://www.nvidia.com/en-us/software/nvidia-app/"
        Write-Host "    Download the installer into your Downloads folder (or this folder)," -ForegroundColor Yellow
        Write-Host "    then press Enter to continue..." -ForegroundColor Yellow
        Read-Host | Out-Null
        $installer = Find-NvAppInstaller
        if (-not $installer) {
            throw "Installer still not found. Please download NVIDIA_app*.exe and run CLICK.HERE.ALL.RUN.bat again."
        }
    }

    Write-Host "[+] Found installer: $installer" -ForegroundColor Green

    $sevenZip = Find-7Zip
    if (-not $sevenZip) {
        Write-Host "[!] 7-Zip not found. Opening official 7-Zip download page..." -ForegroundColor Yellow
        Start-Process "https://www.7-zip.org/"
        throw "Please install 7-Zip (or place 7z.exe in this folder), then run CLICK.HERE.ALL.RUN.bat again."
    }

    $extractDir = Join-Path $env:SystemDrive "NVIDIA\NVAPP_ALLCARDS"
    if (Test-Path $extractDir) {
        Remove-Item -Path $extractDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    New-Item -ItemType Directory -Path $extractDir -Force | Out-Null

    Write-Host "[*] Extracting installer with 7-Zip (please wait)..." -ForegroundColor Cyan
    & $sevenZip x $installer "-o$extractDir" -y | Out-Null
    $setupExe = Join-Path $extractDir "setup.exe"
    if (-not (Test-Path $setupExe)) {
        throw "Extraction failed: setup.exe not found in $extractDir"
    }

    Write-Host "[*] Launching NVIDIA App setup with -skipGPUCheck (bypasses 0xE6000000)..." -ForegroundColor Green
    Write-Host "    Complete the installer window on your screen, then wait here." -ForegroundColor Yellow
    $proc = Start-Process -FilePath $setupExe -ArgumentList "-skipGPUCheck" -WorkingDirectory $extractDir -Wait -PassThru
    Write-Host "[*] Installer finished (exit code: $($proc.ExitCode))." -ForegroundColor Cyan

    if (-not (Test-Path $nvAppWww)) {
        throw "NVIDIA App directory was not found after setup. Installation may have been cancelled."
    }
}

# Step 2: Apply the UI driver-gate & Auto Tuning patches
Write-Host ""
Write-Host "[*] Applying NVIDIA App All Cards patches..." -ForegroundColor Cyan
if (-not (Test-Path $patchScript)) {
    throw "patch_nvidia_app.ps1 not found next to this script."
}
& $patchScript

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  ALL DONE! You can now launch NVIDIA App from Start Menu." -ForegroundColor Green
Write-Host "  To restore original files, run: RESTORE.ORIGINAL.bat" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Green
