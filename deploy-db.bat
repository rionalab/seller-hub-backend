@echo off
pushd "%~dp0"
dotnet run --project database/Puva.Backend.Database
set "result=%errorlevel%"
popd
exit /b %result%
