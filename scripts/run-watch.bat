@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "ASPNETCORE_ENVIRONMENT=Development"
dotnet watch --project src/Seller.Api run --urls http://localhost:5080
set "result=%errorlevel%"
popd
exit /b %result%
