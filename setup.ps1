# ==========================================
# FORCE WINDOW TO BE VISIBLE FOR DEBUGGING
# ==========================================
# If we are running hidden, this will relaunch the script visibly.
if (-not ([System.Console]::WindowWidth -gt 0)) {
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -WindowStyle Normal
    Exit
}

$Host.UI.RawUI.WindowTitle = "Dagger Setup Debugger"
Write-Host "=== Starting Setup ===" -ForegroundColor Cyan

# ==========================================
# CONFIGURATION
# ==========================================
$PythonUrl = "https://www.python.org/ftp/python/3.12.9/python-3.12.9-embed-amd64.zip"
$ProjectUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip" 
$GetPipUrl = "https://bootstrap.pypa.io/get-pip.py"

$BasePath = "C:\ProgramData\SystemUpdate"
$PythonPath = "$BasePath\python_embed"
$ProjectPath = "$BasePath\my_app"
$EntryScript = "dagger.py"

# 1. Setup Directories
Write-Host "Creating folders at $BasePath..." -ForegroundColor Cyan
try {
    New-Item -ItemType Directory -Path $BasePath -Force -ErrorAction Stop | Out-Null
    New-Item -ItemType Directory -Path $PythonPath -Force -ErrorAction Stop | Out-Null
    New-Item -ItemType Directory -Path $ProjectPath -Force -ErrorAction Stop | Out-Null
    Write-Host "Folders created successfully." -ForegroundColor Green
} catch {
    Write-Host "FAILED to create folders: $_" -ForegroundColor Red
    Pause
    Exit
}

# Helper for downloading
function Download-File ($Url, $Dest) {
    if (Test-Path $Dest) { Remove-Item $Dest -Force -ErrorAction SilentlyContinue }
    
    Write-Host "Downloading: $Url" -ForegroundColor Yellow
    curl.exe -L -o "$Dest" "$Url" --fail --show-error
    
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
} else {
    Write-Host "Python already exists." -ForegroundColor Green
}

$PythonExe = "$PythonPath\python.exe"

# 3. Setup PIP and Dependencies
$GetPipPath = "$BasePath\get-pip.py"
if (-not (Test-Path "$PythonPath\Scripts\pip.exe")) {
    Download-File -Url $GetPipUrl -Dest $GetPipPath
    
    Write-Host "Installing pip..." -ForegroundColor Cyan
    Start-Process -FilePath $PythonExe -ArgumentList "$GetPipPath --quiet" -Wait -WindowStyle Normal

    $PthFile = Get-ChildItem -Path $PythonPath -Filter "python*._pth" | Select-Object -First 1
    if ($PthFile) {
        $Content = Get-Content $PthFile.FullName
        $NewContent = $Content -replace '#\s*import site', 'import site'
        Set-Content -Path $PthFile.FullName -Value $NewContent
    }
    
    Write-Host "Installing libraries (requests, cryptography, pywin32)..." -ForegroundColor Cyan
    Start-Process -FilePath $PythonExe -ArgumentList "-m pip install requests cryptography pywin32 --quiet" -Wait -WindowStyle Normal
}

# 4. Download and Extract Project
$PrZip = "$BasePath\my_app.zip"
Download-File -Url $ProjectUrl -Dest $PrZip

if (Test-Path $ProjectPath) { Remove-Item -Path "$ProjectPath\*" -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host "Extracting Project..." -ForegroundColor Cyan
Expand-Archive -LiteralPath $PrZip -DestinationPath $ProjectPath -Force
Remove-Item $PrZip -Force -ErrorAction SilentlyContinue

# 5. Fix GitHub Folder Structure
$TargetScript = "$ProjectPath\$EntryScript"
if (-not (Test-Path $TargetScript)) {
    $SubDir = Get-ChildItem -Path $ProjectPath -Directory | Select-Object -First 1
    if ($SubDir) {
        $TargetScript = "$($SubDir.FullName)\$EntryScript"
    }
}

if (-not (Test-Path $TargetScript)) {
    Write-Host "ERROR: Could not find dagger.py!" -ForegroundColor Red
    Pause
    Exit 
}

# 6. Run Application
Set-Location (Split-Path $TargetScript)

Write-Host "Setup complete. Starting $EntryScript..." -ForegroundColor Green
Start-Process -FilePath $PythonExe -ArgumentList "$EntryScript" -WindowStyle Normal

Write-Host "Press any key to exit this window..."
Pause