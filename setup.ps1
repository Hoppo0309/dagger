# ==========================================
# CONFIGURATION
# ==========================================
$PythonUrl = "https://www.python.org/ftp/python/3.12.9/python-3.12.9-embed-amd64.zip"
$ProjectUrl = "https://github.com/thomas39521/dagger/archive/refs/heads/main.zip" 
$GetPipUrl = "https://bootstrap.pypa.io/get-pip.py"

$ProxyUrl = "http://127.0.0.1:17891" # YOUR PROXY

$BasePath = "C:\ProgramData\SystemUpdate"
$PythonPath = "$BasePath\python_embed"
$ProjectPath = "$BasePath\my_app"
$EntryScript = "dagger.py"

$ErrorActionPreference = "Stop"

# 1. Setup Directories
if (-not (Test-Path $PythonPath)) { New-Item -ItemType Directory -Path $PythonPath -Force | Out-Null }
if (-not (Test-Path $ProjectPath)) { New-Item -ItemType Directory -Path $ProjectPath -Force | Out-Null }

# Helper for downloading via proxy
function Download-File ($Url, $Dest) {
    if (Test-Path $Dest) { return }
    Write-Host "Downloading: $Url" -ForegroundColor Cyan
    curl.exe -L -x "$ProxyUrl" -o "$Dest" "$Url" --fail --show-error --connect-timeout 15
    
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $Dest)) {
        Write-Host "curl failed. Trying Invoke-WebRequest..." -ForegroundColor Yellow
        Invoke-WebRequest -Uri $Url -OutFile $Dest -Proxy $ProxyUrl -UseBasicParsing -TimeoutSec 30
    }
}

# 2. Download and Extract Python
$PyZip = "$BasePath\py_embed.zip"
Download-File -Url $PythonUrl -Dest $PyZip
Write-Host "Extracting Python..." -ForegroundColor Cyan
Expand-Archive -LiteralPath $PyZip -DestinationPath $PythonPath -Force
Remove-Item $PyZip -Force

$PythonExe = "$PythonPath\python.exe"

# 3. Setup PIP and Dependencies
$GetPipPath = "$BasePath\get-pip.py"
Download-File -Url $GetPipUrl -Dest $GetPipPath

Write-Host "Installing pip..." -ForegroundColor Cyan
Start-Process -FilePath $PythonExe -ArgumentList "$GetPipPath --quiet --proxy $ProxyUrl" -Wait -WindowStyle Hidden

# Enable 'site'
$PthFile = Get-ChildItem -Path $PythonPath -Filter "python*._pth" | Select-Object -First 1
if ($PthFile) {
    $Content = Get-Content $PthFile.FullName
    $NewContent = $Content -replace '#\s*import site', 'import site'
    Set-Content -Path $PthFile.FullName -Value $NewContent
    Write-Host "Enabled site-packages in ._pth" -ForegroundColor Cyan
}

Write-Host "Installing dependencies (this might take a minute)..." -ForegroundColor Cyan
# Using a faster PyPI mirror if the main one is blocked by your proxy
Start-Process -FilePath $PythonExe -ArgumentList "-m pip install requests cryptography pywin32 --quiet --proxy $ProxyUrl --index-url https://pypi.org/simple" -Wait -WindowStyle Hidden

# Verify installation
Write-Host "Verifying dependencies..." -ForegroundColor Cyan
$Verify = & $PythonExe -c "import requests; print('OK')"
if ($Verify -ne "OK") {
    Write-Host "ERROR: Failed to install required libraries." -ForegroundColor Red
    # Pause so you can see the error if running visibly
    Start-Sleep -Seconds 5
    Exit
}

# 4. Download and Extract Project
$PrZip = "$BasePath\my_app.zip"
Download-File -Url $ProjectUrl -Dest $PrZip
Write-Host "Extracting project..." -ForegroundColor Cyan
Expand-Archive -LiteralPath $PrZip -DestinationPath $ProjectPath -Force
Remove-Item $PrZip -Force

# 5. Fix GitHub Folder Structure
$TargetScript = "$ProjectPath\$EntryScript"
if (-not (Test-Path $TargetScript)) {
    $SubDir = Get-ChildItem -Path $ProjectPath -Directory | Select-Object -First 1
    if ($SubDir) {
        $TargetScript = "$($SubDir.FullName)\$EntryScript"
    }
}

if (-not (Test-Path $TargetScript)) {
    Write-Host "ERROR: Could not find $EntryScript." -ForegroundColor Red
    Start-Sleep -Seconds 5
    Exit
}

# 6. Run Application
# Set location to the folder containing dagger.py
Set-Location (Split-Path $TargetScript)

Write-Host "Setup complete. Starting $EntryScript..." -ForegroundColor Green

# We use -WindowStyle Normal here for the FIRST run to ensure it actually starts. 
# If it works, change to -WindowStyle Hidden.
Start-Process -FilePath $PythonExe -ArgumentList "$EntryScript" -WindowStyle Normal