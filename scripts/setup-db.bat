@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0database.ps1" -Mode Setup
exit /b %errorlevel%
