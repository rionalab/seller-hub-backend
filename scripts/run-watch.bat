@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "ASPNETCORE_ENVIRONMENT=Development"
dotnet watch --project src/Services/Commerce/Seller.Commerce.Api run --urls http://localhost:5080
set "result=%errorlevel%"
popd
exit /b %result%
