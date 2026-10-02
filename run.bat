@echo off
setlocal
pushd "%~dp0"
set "ASPNETCORE_ENVIRONMENT=Development"
dotnet run --project src/Seller.Backend.Api --urls http://localhost:5080
set "result=%errorlevel%"
popd
exit /b %result%
