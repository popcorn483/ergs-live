@echo off
title AI Dock - uninstall
set "DEST=%LOCALAPPDATA%\AIDock"
if exist "%DEST%\AIDock.ps1" powershell -NoProfile -ExecutionPolicy Bypass -File "%DEST%\AIDock.ps1" -Uninstall
timeout /t 1 >nul
rmdir /s /q "%DEST%"
echo AI Dock has been removed.
pause
