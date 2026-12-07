@echo off
title AI Dock - install
set "DEST=%LOCALAPPDATA%\AIDock"
echo.
echo  Installing AI Dock...
if not exist "%DEST%" mkdir "%DEST%"
echo  [1/4] Closing the old dock if it is running...
if exist "%DEST%\AIDock.ps1" powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0AIDock.ps1" -Uninstall >nul 2>&1
echo  [2/4] Copying files...
copy /y "%~dp0AIDock.ps1" "%DEST%\" >nul
copy /y "%~dp0Start-AIDock.vbs" "%DEST%\" >nul
if not exist "%DEST%\apps.json" copy /y "%~dp0apps.json" "%DEST%\" >nul
powershell -NoProfile -NonInteractive -Command "Get-ChildItem -LiteralPath $env:LOCALAPPDATA\AIDock | Unblock-File" >nul 2>&1
echo  [3/4] Setting up start at log-in and the Start menu entry...
powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%DEST%\AIDock.ps1" -SetStartup
echo  [4/4] Starting the dock...
start "" wscript.exe "%DEST%\Start-AIDock.vbs"
echo.
echo  Done. AI Dock should appear on the right-hand side of your main screen in a few seconds.
echo  If you close it, reopen it from the Start menu: search for "AI Dock".
echo.
pause
