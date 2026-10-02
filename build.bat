@echo off
pushd "%~dp0"
dotnet build Puva.Backend.slnx -c Release
set "result=%errorlevel%"
popd
exit /b %result%
