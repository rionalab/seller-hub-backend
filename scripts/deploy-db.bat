@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0database.ps1" -Mode Deploy
set "result=%errorlevel%"
if not "%result%"=="0" if /i not "%~1"=="--no-pause" (
    echo.
    echo Deploy database gagal. Lihat pesan error di atas.
    pause
)
exit /b %result%
