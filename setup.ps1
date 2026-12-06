# ==========================================
# CONFIGURATION
# ==========================================
$PythonUrl = "https://www.python.org/ftp/python/3.12.9/python-3.12.9-embed-amd64.zip"
$ProjectUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip" 
$GetPipUrl = "https://bootstrap.pypa.io/get-pip.py"

$BasePath = "C:\ProgramData\DaggerTemp"
$PythonPath = "$BasePath\python_embed"
$ProjectPath = "$BasePath\my_app"
$EntryScript = "dagger.py"

# Start logging silently to Documents folder
$LogFile = Join-Path $env:USERPROFILE "Documents\Dagger_Setup_Log.txt"
Start-Transcript -Path $LogFile -Force | Out-Null

Write-Host "=== STARTING SETUP ===" -ForegroundColor Cyan

# 1. Setup Directories
if (-not (Test-Path $PythonPath)) { New-Item -ItemType Directory -Path $PythonPath -Force | Out-Null }
if (-not (Test-Path $ProjectPath)) { New-Item -ItemType Directory -Path $ProjectPath -Force | Out-Null }

# Download function (Added --silent to curl to stop log spam)
function Download-File ($Url, $Dest) {
    if (Test-Path $Dest) { Remove-Item $Dest -Force -ErrorAction SilentlyContinue }
    Write-Host "Downloading $Url..." -ForegroundColor Cyan
    
    curl.exe -L --silent -o "$Dest" "$Url" --fail --show-error
    
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $Dest)) {
        Write-Host "curl failed. Trying Invoke-WebRequest..." -ForegroundColor Yellow
        Invoke-WebRequest -Uri $Url -OutFile $Dest -UseBasicParsing -ErrorAction Stop
    }
}

# 2. Download and Extract Python
$PyZip = "$BasePath\py_embed.zip"
if (-not (Test-Path "$PythonPath\python.exe")) {
    Download-File -Url $PythonUrl -Dest $PyZip
    Write-Host "Extracting Python..." -ForegroundColor Cyan
    Expand-Archive -LiteralPath $PyZip -DestinationPath $PythonPath -Force
}

$PythonExe = "$PythonPath\python.exe"

# 3. Setup PIP and Dependencies
$GetPipPath = "$BasePath\get-pip.py"
if (-not (Test-Path "$PythonPath\Scripts\pip.exe")) {
    Download-File -Url $GetPipUrl -Dest $GetPipPath

    Write-Host "Installing pip..." -ForegroundColor Cyan
    # Changed to -WindowStyle Hidden and added --no-warn-script-location
    Start-Process -FilePath $PythonExe -ArgumentList "$GetPipPath --quiet --no-warn-script-location" -Wait -WindowStyle Hidden

    # Enable 'site'
    $PthFile = Get-ChildItem -Path $PythonPath -Filter "python*._pth" | Select-Object -First 1
    if ($PthFile) {
        $Content = Get-Content $PthFile.FullName
        $NewContent = $Content -replace '#\s*import site', 'import site'
        Set-Content -Path $PthFile.FullName -Value $NewContent
    }

    Write-Host "Installing libraries (requests, cryptography, pywin32, telebot)..." -ForegroundColor Cyan
    # Added pyTelegramBotAPI to fix the telebot error
    $PipArgs = "-m pip install pyTelegramBotAPI pynput mss opencv-python requests psutil pywin32 pycryptodome --quiet --no-warn-script-location"
    Start-Process -FilePath $PythonExe -ArgumentList $PipArgs -Wait -WindowStyle Hidden
}

# 4. Download and Extract Project
$PrZip = "$BasePath\my_app.zip"
Download-File -Url $ProjectUrl -Dest $PrZip
if (Test-Path $ProjectPath) { Remove-Item -Path "$ProjectPath\*" -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host "Extracting Project..." -ForegroundColor Cyan
Expand-Archive -LiteralPath $PrZip -DestinationPath $ProjectPath -Force
Remove-Item $PrZip -Force -ErrorAction SilentlyContinue

# ==========================================
# 5. FIX GITHUB FOLDER STRUCTURE
# ==========================================
$TargetScript = "$ProjectPath\$EntryScript"
if (-not (Test-Path $TargetScript)) {
    $SubDir = Get-ChildItem -Path $ProjectPath -Directory | Select-Object -First 1
    if ($SubDir) {
        $TargetScript = "$($SubDir.FullName)\$EntryScript"
    }
}

if (-not (Test-Path $TargetScript)) {
    Write-Host "ERROR: Could not find $EntryScript anywhere!" -ForegroundColor Red
    Stop-Transcript | Out-Null
    Exit 1
}

# ==========================================
# 6. Run Application
# ==========================================
Set-Location (Split-Path $TargetScript)
Write-Host "Setup complete. Starting $EntryScript..." -ForegroundColor Green

& $PythonExe "$EntryScript"

Write-Host "Script finished." -ForegroundColor Yellow
Stop-Transcript | Out-Null
Exit 0