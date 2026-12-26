@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Setup.ps1"
if errorlevel 1 (echo Setup failed. See the error above. & pause & exit /b 1)
echo Setup ready.
pause
