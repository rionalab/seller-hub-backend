@echo off
pushd "%~dp0"
dotnet build Seller.Backend.slnx -c Release
set "result=%errorlevel%"
popd
exit /b %result%
