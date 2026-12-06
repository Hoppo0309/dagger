param()

$ErrorActionPreference = "Stop"

# ==================== HARDCODED CONFIG ====================
$PythonVersion = "3.11.9"
$PythonUrl     = "https://www.python.org/ftp/python/$PythonVersion/python-$PythonVersion-embed-amd64.zip"
$ProjectZipUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip"
$ProjectEntryScript = "dagger.py"
# ===========================================================

try {
    $RandomId = (New-Guid).ToString("N").Substring(0, 8)
    $SafeRoot = Join-Path $env:LOCALAPPDATA "DaggerRun_$RandomId"
    New-Item -ItemType Directory -Path $SafeRoot -Force | Out-Null

    $EmbedDir   = Join-Path $SafeRoot "py"
    $ProjectDir = Join-Path $SafeRoot "proj"
    $ZipPath    = Join-Path $SafeRoot "py.zip"
    $ProjZip    = Join-Path $SafeRoot "proj.zip"
    $PthFile    = Join-Path $EmbedDir "python311._pth"
    $PythonExe  = Join-Path $EmbedDir "python.exe"
    $GetPipPath = Join-Path $SafeRoot "get-pip.py"

    Write-Host "[1/6] Downloading Python embeddable..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $PythonUrl -OutFile $ZipPath -UseBasicParsing
    Expand-Archive -Path $ZipPath -DestinationPath $EmbedDir -Force
    Remove-Item $ZipPath -Force

    Write-Host "[2/6] Configuring _pth..." -ForegroundColor Cyan
    $pth = Get-Content $PthFile
    $pth = $pth -replace '^#import site', 'import site'
    if ($pth -notcontains 'Lib\site-packages') { $pth = @('Lib\site-packages') + $pth }
    Set-Content -Path $PthFile -Value $pth

    Write-Host "[3/6] Ensuring pip..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri "https://bootstrap.pypa.io/get-pip.py" -OutFile $GetPipPath -UseBasicParsing
    & $PythonExe $GetPipPath --no-warn-script-location
    Remove-Item $GetPipPath -Force

    Write-Host "[4/6] Installing dagger-io..." -ForegroundColor Cyan
    & $PythonExe -m pip install dagger-io --no-warn-script-location
    if ($LASTEXITCODE -ne 0) { throw "pip install dagger-io failed" }

    Write-Host "[5/6] Downloading project..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $ProjectZipUrl -OutFile $ProjZip -UseBasicParsing
    $tmpExtract = Join-Path $SafeRoot "_x"
    Expand-Archive -Path $ProjZip -DestinationPath $tmpExtract -Force
    Remove-Item $ProjZip -Force

    $top = Get-ChildItem -Path $tmpExtract -Directory | Select-Object -First 1
    if (-not $top) { throw "Project zip empty" }
    Move-Item -Path $top.FullName -Destination $ProjectDir
    Remove-Item -Recurse -Force $tmpExtract

    Write-Host "[6/6] Running..." -ForegroundColor Cyan
    $entry = Join-Path $ProjectDir $ProjectEntryScript
    if (-not (Test-Path $entry)) { throw "Entry not found: $entry" }

    Write-Host "`n========== Running $ProjectEntryScript ==========" -ForegroundColor Green
    Push-Location $ProjectDir
    try {
        & $PythonExe $entry
        $exitCode = $LASTEXITCODE
    } finally { Pop-Location }

    Write-Host "========== Exit: $exitCode ==========" -ForegroundColor Green

} catch {
    Write-Host "`n[ERROR] An error occurred:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    $exitCode = 1
}

Write-Host "`nPress any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
exit $exitCode