@echo off
setlocal
pushd "%~dp0.." || exit /b 1
set "SELLER_OPENAPI_OUTPUT=%cd%\docs\openapi.json"
dotnet test tests/Seller.Api.Tests -c Release --filter FullyQualifiedName~Get_WhenExportingContract_ContainsOnlyActiveRoutesAsync
set "result=%errorlevel%"
popd
exit /b %result%
