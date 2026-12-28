@echo off
setlocal
pushd "%~dp0.." || exit /b 1
dotnet build Seller.slnx --no-restore
if errorlevel 1 goto failed
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test-store-access.ps1" -ProductsOnly
if errorlevel 1 goto failed
popd
exit /b 0
:failed
popd
exit /b 1
