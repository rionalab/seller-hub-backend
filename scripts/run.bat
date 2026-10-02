@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "ASPNETCORE_ENVIRONMENT=Development"
dotnet run --project src/Services/Commerce/Seller.Commerce.Api --urls http://localhost:5080
set "result=%errorlevel%"
popd
exit /b %result%
