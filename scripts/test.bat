@echo off
pushd "%~dp0.." || exit /b 1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "tests\Tooling\DatabaseScripts.Tests.ps1"
if errorlevel 1 (
    popd
    exit /b 1
)
dotnet test Seller.slnx -c Release
set "result=%errorlevel%"
popd
exit /b %result%
