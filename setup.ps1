param()

$ErrorActionPreference = "Stop"

# ==================== HARDCODED CONFIG ====================
$PythonVersion = "3.12.3"
$PythonUrl     = "https://www.python.org/ftp/python/$PythonVersion/python-$PythonVersion-embed-amd64.zip"
$ProjectZipUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip"
$ProjectEntryScript = "dagger.py"
# ===========================================================

try {
    # Create a random directory to avoid permission/policy blocking issues
    $RandomId = (New-Guid).ToString("N").Substring(0, 8)
    $SafeRoot = Join-Path $env:LOCALAPPDATA "DaggerRun_$RandomId"
    New-Item -ItemType Directory -Path $SafeRoot -Force | Out-Null

    $EmbedDir   = Join-Path $SafeRoot "py"
    $ProjectDir = Join-Path $SafeRoot "proj"
    $ZipPath    = Join-Path $SafeRoot "py.zip"
    $ProjZip    = Join-Path $SafeRoot "proj.zip"
    
    # Dynamically get the ._pth file name (e.g., python312._pth)
    $ShortVersion = $PythonVersion.Substring(0, 4) -replace '\.', ''
    $PthFile      = Join-Path $EmbedDir "python$($ShortVersion)._pth"
    
    $PythonExe  = Join-Path $EmbedDir "python.exe"
    $GetPipPath = Join-Path $SafeRoot "get-pip.py"

    Write-Host "[1/6] Downloading Python $PythonVersion embeddable..." -ForegroundColor Cyan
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

    Write-Host "[4/6] Installing build tools and pipreqs..." -ForegroundColor Cyan
    
    # 1. Install build tools FIRST to prevent the setuptools build error
    & $PythonExe -m pip install setuptools wheel --no-warn-script-location
    if ($LASTEXITCODE -ne 0) { throw "pip install setuptools/wheel failed" }

    # 2. Then install pipreqs separately
    & $PythonExe -m pip install pipreqs --no-warn-script-location
    if ($LASTEXITCODE -ne 0) { throw "pip install pipreqs failed" }

    Write-Host "[5/6] Downloading project..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri $ProjectZipUrl -OutFile $ProjZip -UseBasicParsing
    $tmpExtract = Join-Path $SafeRoot "_x"
    Expand-Archive -Path $ProjZip -DestinationPath $tmpExtract -Force
    Remove-Item $ProjZip -Force

    $top = Get-ChildItem -Path $tmpExtract -Directory | Select-Object -First 1
    if (-not $top) { throw "Project zip empty" }
    Move-Item -Path $top.FullName -Destination $ProjectDir
    Remove-Item -Recurse -Force $tmpExtract

    # ---------- 6. DYNAMIC REQUIREMENTS SCANNING & RUNNING ----------
    Write-Host "[6/6] Scanning project for dependencies and running..." -ForegroundColor Cyan
    
    $ReqFile = Join-Path $ProjectDir "requirements.txt"
    
    # Run pipreqs to automatically generate requirements.txt based on imports
    & $PythonExe -m pipreqs $ProjectDir --force --encoding=utf8 --savepath $ReqFile
    
    if (Test-Path $ReqFile) {
        Write-Host "Installing dynamically detected requirements..." -ForegroundColor Cyan
        & $PythonExe -m pip install -r $ReqFile --no-warn-script-location
        if ($LASTEXITCODE -ne 0) { throw "Failed to install dynamic requirements" }
    } else {
        Write-Host "No external dependencies detected." -ForegroundColor Yellow
    }

    # RUN THE SCRIPT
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