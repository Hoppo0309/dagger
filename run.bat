@echo off
setlocal
chcp 65001 >nul

:: Define proxy if needed (e.g., set PROXY=http://127.0.0.1:7890)
set "PROXY="

echo Starting Dagger Embedded Python Setup...
echo.

:: Execute the PowerShell script
if defined PROXY (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0download_extract_run.ps1" -Proxy "%PROXY%"
) else (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0download_extract_run.ps1"
)

if %errorlevel% neq 0 (
    echo.
    echo [ERROR] Task failed. Check the output above.
    pause
)
endlocal