param()

$ErrorActionPreference = "Stop"

# ==================== HARDCODED CONFIG ====================
$PythonVersion = "3.11.9"
$PythonUrl     = "https://www.python.org/ftp/python/$PythonVersion/python-$PythonVersion-embed-amd64.zip"
$ProjectZipUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip"
$ProjectEntryScript = "dagger.py"
# ===========================================================

# ---------- Permission-safe root: user's LocalAppData + random subdir ----------
# Using a random GUID as the working directory name avoids "fixed path" based restrictions
$RandomId = (New-Guid).ToString("N").Substring(0, 8)
$SafeRoot = Join-Path $env:LOCALAPPDATA "DaggerRun_$RandomId"

# If an old DaggerRun exists, do not reuse or delete it—just use a new random directory each time.
# This ensures every run is in a "fresh path" with no residual permission issues.

Write-Host "Safe working directory: $SafeRoot" -ForegroundColor DarkGray
New-Item -ItemType Directory -Path $SafeRoot -Force | Out-Null

$EmbedDir   = Join-Path $SafeRoot "py"
$ProjectDir = Join-Path $SafeRoot "proj"
$ZipPath    = Join-Path $SafeRoot "py.zip"
$ProjZip    = Join-Path $SafeRoot "proj.zip"
$PthFile    = Join-Path $EmbedDir "python311._pth"
$PythonExe  = Join-Path $EmbedDir "python.exe"
$GetPipPath = Join-Path $SafeRoot "get-pip.py"

# ---------- 1. Python embeddable ----------
Write-Host "[1/6] Downloading Python embeddable..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $PythonUrl -OutFile $ZipPath -UseBasicParsing
Expand-Archive -Path $ZipPath -DestinationPath $EmbedDir -Force
Remove-Item $ZipPath -Force

# ---------- 2. Fix _pth ----------
Write-Host "[2/6] Configuring _pth..." -ForegroundColor Cyan
$pth = Get-Content $PthFile
$pth = $pth -replace '^#import site', 'import site'
if ($pth -notcontains 'Lib\site-packages') { $pth = @('Lib\site-packages') + $pth }
Set-Content -Path $PthFile -Value $pth

# ---------- 3. pip ----------
Write-Host "[3/6] Ensuring pip..." -ForegroundColor Cyan
Invoke-WebRequest -Uri "https://bootstrap.pypa.io/get-pip.py" -OutFile $GetPipPath -UseBasicParsing
& $PythonExe $GetPipPath --no-warn-script-location
Remove-Item $GetPipPath -Force

# ---------- 4. dagger-io ----------
Write-Host "[4/6] Installing dagger-io..." -ForegroundColor Cyan
& $PythonExe -m pip install dagger-io --no-warn-script-location
if ($LASTEXITCODE -ne 0) { Write-Error "pip install dagger-io failed"; exit 1 }

# ---------- 5. Project ----------
Write-Host "[5/6] Downloading project..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $ProjectZipUrl -OutFile $ProjZip -UseBasicParsing
$tmpExtract = Join-Path $SafeRoot "_x"
Expand-Archive -Path $ProjZip -DestinationPath $tmpExtract -Force
Remove-Item $ProjZip -Force

$top = Get-ChildItem -Path $tmpExtract -Directory | Select-Object -First 1
if (-not $top) { Write-Error "Project zip empty"; exit 1 }
Move-Item -Path $top.FullName -Destination $ProjectDir
Remove-Item -Recurse -Force $tmpExtract

# ---------- 6. Run ----------
$entry = Join-Path $ProjectDir $ProjectEntryScript
if (-not (Test-Path $entry)) { Write-Error "Entry not found: $entry"; exit 1 }

Write-Host "`n========== Running ==========" -ForegroundColor Green
Push-Location $ProjectDir
try {
    & $PythonExe $entry
    $exitCode = $LASTEXITCODE
} finally { Pop-Location }

# Optional cleanup: delete this run's random directory to free space (comment out to keep logs)
# Remove-Item -Recurse -Force $SafeRoot -ErrorAction SilentlyContinue

Write-Host "========== Exit: $exitCode ==========" -ForegroundColor Green
exit $exitCode