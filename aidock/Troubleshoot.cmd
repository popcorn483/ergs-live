@echo off
title AI Dock - troubleshoot
set "DEST=%LOCALAPPDATA%\AIDock"
echo.
echo  Stopping any stuck copies of AI Dock (this closes any PowerShell windows)...
taskkill /F /IM powershell.exe >nul 2>&1
if not exist "%DEST%" mkdir "%DEST%"
if exist "%~dp0AIDock.ps1" copy /y "%~dp0AIDock.ps1" "%DEST%\" >nul
if exist "%~dp0Start-AIDock.vbs" copy /y "%~dp0Start-AIDock.vbs" "%DEST%\" >nul
if not exist "%DEST%\apps.json" if exist "%~dp0apps.json" copy /y "%~dp0apps.json" "%DEST%\" >nul
echo.
echo  ---- earlier errors (if any) ----
if exist "%DEST%\error.log" type "%DEST%\error.log"
if exist "%TEMP%\AIDock-error.log" type "%TEMP%\AIDock-error.log"
echo  ---------------------------------
echo.
echo  Starting AI Dock with each step shown:
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%DEST%\AIDock.ps1" -Trace
echo.
echo  AI Dock has stopped.
pause
