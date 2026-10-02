@echo off
pushd "%~dp0"
dotnet run --project src/Services/Commerce/Seller.Commerce.Database
set "result=%errorlevel%"
popd
exit /b %result%
