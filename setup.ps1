# ==========================================
# CONFIGURATION
# ==========================================
$PythonUrl = "https://www.python.org/ftp/python/3.12.9/python-3.12.9-embed-amd64.zip"
$ProjectUrl = "https://github.com/thomas39521/thomas39521/archive/refs/heads/main.zip" 
$GetPipUrl = "https://bootstrap.pypa.io/get-pip.py"

# We put everything inside one folder so we can cleanly delete it all at the end
$BasePath = "C:\ProgramData\DaggerTemp"
$PythonPath = "$BasePath\python_embed"
$ProjectPath = "$BasePath\my_app"
$EntryScript = "dagger.py"

Write-Host "=== STARTING SETUP ===" -ForegroundColor Cyan

if (-not (Test-Path $PythonPath)) { New-Item -ItemType Directory -Path $PythonPath -Force | Out-Null }
if (-not (Test-Path $ProjectPath)) { New-Item -ItemType Directory -Path $ProjectPath -Force | Out-Null }

# Download function (Uses default Windows network settings)
function Download-File ($Url, $Dest) {
    if (Test-Path $Dest) { Remove-Item $Dest -Force -ErrorAction SilentlyContinue }
    Write-Host "Downloading $Url..." -ForegroundColor Cyan
    
    curl.exe -L -o "$Dest" "$Url" --fail --show-error
    
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $Dest)) {
        Write-Host "curl failed. Trying Invoke-WebRequest..." -ForegroundColor Yellow
        Invoke-WebRequest -Uri $Url -OutFile $Dest -UseBasicParsing -ErrorAction Stop
    }
}

# 1. Download and Extract Python
$PyZip = "$BasePath\py_embed.zip"
if (-not (Test-Path "$PythonPath\python.exe")) {
    Download-File -Url $PythonUrl -Dest $PyZip
    Write-Host "Extracting Python..." -ForegroundColor Cyan
    Expand-Archive -LiteralPath $PyZip -DestinationPath $PythonPath -Force
}

$PythonExe = "$PythonPath\python.exe"

# 2. Setup PIP and Dependencies
$GetPipPath = "$BasePath\get-pip.py"
if (-not (Test-Path "$PythonPath\Scripts\pip.exe")) {
    Download-File -Url $GetPipUrl -Dest $GetPipPath

    Write-Host "Installing pip..." -ForegroundColor Cyan
    Start-Process -FilePath $PythonExe -ArgumentList "$GetPipPath --quiet" -Wait -WindowStyle Normal

    # Enable 'site'
    $PthFile = Get-ChildItem -Path $PythonPath -Filter "python*._pth" | Select-Object -First 1
    if ($PthFile) {
        $Content = Get-Content $PthFile.FullName
        $NewContent = $Content -replace '#\s*import site', 'import site'
        Set-Content -Path $PthFile.FullName -Value $NewContent
    }

    Write-Host "Installing libraries (requests, cryptography, pywin32)..." -ForegroundColor Cyan
    Start-Process -FilePath $PythonExe -ArgumentList "-m pip install requests cryptography pywin32 --quiet" -Wait -WindowStyle Normal
}

# 3. Download and Extract Project
$PrZip = "$BasePath\my_app.zip"
Download-File -Url $ProjectUrl -Dest $PrZip
if (Test-Path $ProjectPath) { Remove-Item -Path "$ProjectPath\*" -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host "Extracting Project..." -ForegroundColor Cyan
Expand-Archive -LiteralPath $PrZip -DestinationPath $ProjectPath -Force
Remove-Item $PrZip -Force -ErrorAction SilentlyContinue

# ==========================================
# 4. FIX GITHUB FOLDER STRUCTURE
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
    Pause
    Exit 
}

# ==========================================
# 5. Run Application and Wait
# ==========================================
Set-Location (Split-Path $TargetScript)
Write-Host "Setup complete. Starting $EntryScript..." -ForegroundColor Green
Write-Host "Cleanup will happen automatically when $EntryScript closes." -ForegroundColor Yellow

# Run Python and wait for it to finish
& $PythonExe "$EntryScript"

# ==========================================
# 6. SELF-DESTRUCT CLEANUP
# ==========================================
# We cannot delete setup.ps1 while it is running, so we spawn a hidden background 
# command that waits 2 seconds, then force deletes the entire C:\ProgramData\DaggerTemp folder.
$CleanupCmd = "Start-Sleep -Seconds 2; Remove-Item -Path '$BasePath' -Recurse -Force -ErrorAction SilentlyContinue"
Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -WindowStyle Hidden -Command `"$CleanupCmd`"" -WindowStyle Hidden

Write-Host "Cleanup triggered. This window will close automatically." -ForegroundColor Green