<#
.SYNOPSIS
    Creates "Run Dagger.lnk". The shortcut, when launched, downloads
    setup.ps1 from GitHub into a random per-user folder and runs it.
    This script does NOT download anything itself.
#>
param()

$ErrorActionPreference = "Stop"

# ==================== HARDCODED CONFIG ====================
$RemotePs1Url = "https://github.com/thomas39521/dagger/raw/main/setup.ps1"
# ===========================================================

$Shortcut = Join-Path $PSScriptRoot "Run Dagger.lnk"

# ---------- Build the launcher command ----------
# The .lnk targets cmd.exe /c with a one-liner that:
#   1. makes a random per-user dir under %LOCALAPPDATA%
#   2. downloads setup.ps1 into it
#   3. unblocks it (strips Mark-of-the-Web)
#   4. runs it with -ExecutionPolicy Bypass
#
# No .bat file is needed. Everything is inline in the shortcut target.
# %RANDOM% gives us a fresh path each launch -> no fixed-path policy hits.

$innerPs = @"
`$ErrorActionPreference='Stop';
`$root = Join-Path `$env:LOCALAPPDATA ('DaggerRun_' + [guid]::NewGuid().ToString('N').Substring(0,8));
New-Item -ItemType Directory -Path `$root -Force | Out-Null;
`$ps1 = Join-Path `$root 'setup.ps1';
Invoke-WebRequest -Uri '$RemotePs1Url' -OutFile `$ps1 -UseBasicParsing;
Unblock-File -LiteralPath `$ps1 -ErrorAction SilentlyContinue;
& `$ps1;
exit `$LASTEXITCODE
"@

# Escape for embedding into a cmd.exe /c "..." argument.
# -Replace double quotes with "" and strip newlines so it's one line.
$innerPsOneLine = ($innerPs -replace "`r?`n", " ") -replace '"', '""'

$cmdArgs = '/c powershell -NoProfile -ExecutionPolicy Bypass -Command "' + $innerPsOneLine + '"'

# ---------- Create the shortcut ----------
Write-Host "Creating shortcut: $Shortcut" -ForegroundColor Cyan

$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut($Shortcut)
$lnk.TargetPath       = "$env:WINDIR\System32\cmd.exe"
$lnk.Arguments        = $cmdArgs
$lnk.WorkingDirectory = $env:USERPROFILE
$lnk.IconLocation     = "$env:WINDIR\System32\shell32.dll,25"
$lnk.Description      = "Download and run Dagger pipeline (random per-user dir)"
$lnk.WindowStyle      = 1
$lnk.Save()

Write-Host "Done: $Shortcut" -ForegroundColor Green
Write-Host "Double-click it to download + run setup.ps1." -ForegroundColor Green