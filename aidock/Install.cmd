@echo off
title AI Dock - install
set "DEST=%LOCALAPPDATA%\AIDock"
set "RUN=HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
echo.
echo  Installing AI Dock...
if not exist "%DEST%" mkdir "%DEST%"
echo  [1/4] Closing the old dock if it is running...
if exist "%DEST%\dock.pid" for /f "usebackq" %%p in ("%DEST%\dock.pid") do taskkill /F /FI "PID eq %%p" /FI "IMAGENAME eq powershell.exe" >nul 2>&1
echo  [2/4] Copying files...
copy /y "%~dp0AIDock.ps1" "%DEST%\" >nul
copy /y "%~dp0Start-AIDock.vbs" "%DEST%\" >nul
if not exist "%DEST%\apps.json" copy /y "%~dp0apps.json" "%DEST%\" >nul
echo  [3/4] Setting AI Dock to start when you log in...
reg add "%RUN%" /v AIDock /t REG_SZ /d "\"%SystemRoot%\System32\wscript.exe\" \"%DEST%\Start-AIDock.vbs\"" /f >nul 2>&1
if errorlevel 1 (echo        Could not set start at log-in on this computer.) else (echo        Start at log-in: ON)
echo  [4/4] Starting the dock...
start "" "%SystemRoot%\System32\wscript.exe" "%DEST%\Start-AIDock.vbs"
echo.
echo  Done. AI Dock should appear on the right-hand side of your main screen shortly.
echo  It adds "AI Dock" to your Start menu by itself, so you can reopen it after closing it.
echo.
pause
