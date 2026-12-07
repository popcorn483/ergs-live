@echo off
title AI Dock - uninstall
set "DEST=%LOCALAPPDATA%\AIDock"
if exist "%DEST%\dock.pid" for /f "usebackq" %%p in ("%DEST%\dock.pid") do taskkill /F /FI "PID eq %%p" /FI "IMAGENAME eq powershell.exe" >nul 2>&1
if exist "%DEST%\AIDock.ps1" powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%DEST%\AIDock.ps1" -Uninstall
timeout /t 1 >nul
rmdir /s /q "%DEST%"
echo AI Dock has been removed.
pause
