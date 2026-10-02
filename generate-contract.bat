@echo off
setlocal
pushd "%~dp0"
set "SELLER_OPENAPI_OUTPUT=%cd%\docs\openapi.json"
dotnet test tests/Services/Commerce/Seller.Commerce.Api.Tests -c Release --filter FullyQualifiedName~OpenApiDocumentsImplementedRoute
set "result=%errorlevel%"
popd
exit /b %result%
