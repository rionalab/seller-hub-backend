@echo off
pushd "%~dp0.." || exit /b 1
dotnet build Seller.slnx -c Release
set "result=%errorlevel%"
popd
exit /b %result%
