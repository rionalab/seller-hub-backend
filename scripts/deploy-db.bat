@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0database.ps1" -Mode Deploy
exit /b %errorlevel%
