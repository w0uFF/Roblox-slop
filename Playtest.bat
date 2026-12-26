@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Playtest.ps1"
if errorlevel 1 (echo Build or launch failed. See the error above. & pause & exit /b 1)
