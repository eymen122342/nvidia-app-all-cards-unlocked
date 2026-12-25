# NVIDIA App All Cards

Install and unlock **NVIDIA App** on legacy/unsupported GPUs (tested on **GeForce 920M / Kepler, Driver 425.31**, **NVIDIA App 11.0.9.603**) by bypassing:

1. **Installer Error `0xE6000000`** (unsupported hardware / OS check) using NVIDIA's built-in `-skipGPUCheck` installer flag.
2. **Minimum Driver UI Lock** (`isMinimumDriverInstalled`) that blocks **Home**, **Graphics**, and **System** pages on older driver branches.
3. **Optional Automatic Tuning UI Unlock** (removes the GTX 16 / RTX 20+ UI notice and stuck *"Fetching..."* spinner).

> **Note:** No proprietary NVIDIA binaries or personal data are included. These scripts patch your own local NVIDIA App installation and automatically create `.backup` files before making any change.

---

## Quick Start (One Click)

1. Double-click **`CLICK.HERE.ALL.RUN.bat`** and accept the Administrator (UAC) prompt.
   - If NVIDIA App is **not installed**, it automatically finds `NVIDIA_app*.exe` (or opens the official download page), extracts it with 7-Zip, and launches `setup.exe -skipGPUCheck` to bypass error **`0xE6000000`**.
   - Once installed, it automatically runs `patch_nvidia_app.ps1` to unlock **Home**, **Graphics**, **System**, and the **Automatic Tuning** UI.
2. To undo all patches anytime, double-click **`RESTORE.ORIGINAL.bat`**.

---

## Manual Steps

### Step 1 — Bypass Installer Error `0xE6000000`
1. Download the official NVIDIA App installer (`NVIDIA_app_vX.X.X.X_x64.exe`).
2. Extract it to a folder (e.g. `C:\NVIDIA\NVAPP`) using 7-Zip.
   - *Tip:* Extracting with 7-Zip prevents the self-extractor from deleting the folder after closing.
3. Run the extracted `setup.exe` with NVIDIA's built-in flag:
   ```powershell
   "C:\NVIDIA\NVAPP\setup.exe" -skipGPUCheck
   ```
   This skips `CheckNvGpu` and `CheckIfGPUIsSupported` in `NvApp\NvApp.nvi`.
   - Because `-skipGPUCheck` disables auto-launch at the end of setup, open **NVIDIA App** manually from the Start Menu or Desktop once finished.

### Step 2 — Unlock Home, Graphics & System Pages
Open **PowerShell as Administrator** inside this folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File ".\patch_nvidia_app.ps1"
```

If you only want the minimum-driver bypass (without unlocking the Automatic Tuning UI):

```powershell
powershell -ExecutionPolicy Bypass -File ".\patch_nvidia_app.ps1" -SkipAutoTuningUi
```

### Step 3 — Restore Original Files (Rollback)
Open **PowerShell as Administrator** inside this folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File ".\restore_nvidia_app.ps1"
```

---

## What Changes Are Applied?

| Target | Change | Purpose |
| --- | --- | --- |
| `setup.exe` | `-skipGPUCheck` flag | Skips `CheckNvGpu` & `CheckIfGPUIsSupported` (`0xE6000000`) |
| `www\main.*.js` | `isMinimumDriverInstalled:...` → `isMinimumDriverInstalled:!0` | Unlocks **Home**, **Graphics**, and **System** tabs |
| `www\427.*.js` | `this.isAutoTuneSupported=e` → `this.isAutoTuneSupported=!0` | Hides the GTX 16 / RTX 20+ UI notice *(optional)* |
| `www\427.*.js` | `this.autoTunerToggleState=!1` | Initializes toggle state *(optional)* |
| `www\427.*.js` | `this.isScanResultInProgress=!0` → `!1` | Removes stuck *"Fetching..."* spinner *(optional)* |

---

## Honest Limitations (Legacy GPUs / Old Drivers)
- **Works:** App launches cleanly; **Home**, **Graphics** (supported classic per-game/3D settings), **Drivers**, and **System** tabs open and respond.
- **Does NOT magically add missing hardware/driver features:**
  - Features that require Turing/Ampere/Ada/Blackwell hardware or R5xx+ drivers (e.g., **DLSS overrides**, **OC Scanner / Automatic Tuning**, **Voltage / Power Limit sliders**, **RTX Video**, **NVENC/ShadowPlay** on non-GTX GPUs) cannot be enabled by a frontend JS patch.
  - On Optimus laptops, discrete GPU telemetry cards may show `N/A` while the GPU is asleep.
- **Updates:** When NVIDIA App updates itself, it overwrites the `www\*.js` bundles. Re-run `patch_nvidia_app.ps1` after an update.

---

## Türkçe Özet
1. NVIDIA App kurulum `.exe` dosyasını 7-Zip ile bir klasöre çıkartın (örn. `C:\NVIDIA\NVAPP`).
2. `0xE6000000` hatasını geçmek için şu komutla kurun:
   ```powershell
   "C:\NVIDIA\NVAPP\setup.exe" -skipGPUCheck
   ```
3. Kurulumdan sonra **Yönetici PowerShell** ile `.\patch_nvidia_app.ps1` betiğini çalıştırın.
4. Geri almak için **Yönetici PowerShell** ile `.\restore_nvidia_app.ps1` betiğini çalıştırın.

> *Disclaimer: This project is provided as-is for educational and personal use. Not affiliated with NVIDIA Corporation.*
