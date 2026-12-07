@echo off
title AI Dock - install
set "DEST=%LOCALAPPDATA%\AIDock"
if not exist "%DEST%" mkdir "%DEST%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0AIDock.ps1" -Uninstall >nul 2>&1
copy /y "%~dp0AIDock.ps1" "%DEST%\" >nul
copy /y "%~dp0Start-AIDock.vbs" "%DEST%\" >nul
if not exist "%DEST%\apps.json" copy /y "%~dp0apps.json" "%DEST%\" >nul
powershell -NoProfile -Command "Get-ChildItem -LiteralPath $env:LOCALAPPDATA\AIDock | Unblock-File" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -File "%DEST%\AIDock.ps1" -SetStartup
start "" wscript.exe "%DEST%\Start-AIDock.vbs"
echo.
echo  AI Dock is installed and will start every time you log in.
echo  It should appear on the right-hand side of your main screen in a few seconds.
echo.
pause
