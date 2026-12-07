@echo off
title AI Dock - uninstall
set "DEST=%LOCALAPPDATA%\AIDock"
if exist "%DEST%\dock.pid" for /f "usebackq" %%p in ("%DEST%\dock.pid") do taskkill /F /FI "PID eq %%p" /FI "IMAGENAME eq powershell.exe" >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v AIDock /f >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\AI Dock.lnk" del /f /q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\AI Dock.lnk"
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\AI Dock.lnk" del /f /q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\AI Dock.lnk"
timeout /t 1 >nul
rmdir /s /q "%DEST%"
if exist "N:\AIDock" rmdir /s /q "N:\AIDock"
echo AI Dock has been removed.
pause
