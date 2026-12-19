@echo off
rem build-all.bat - double-click: from a fresh Windows PC to a finished crDroid build (several hours).
rem Installs WSL if needed, creates a WSL distribution, sets up Ubuntu and runs scripts/build-all.sh.
rem Safe to start again at any time. Later updates: scripts\windows\update.bat
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\windows\build-all.ps1" %*
echo.
echo Press any key to close this window . . .
pause >nul
