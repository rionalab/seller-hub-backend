@echo off
pushd "%~dp0"
dotnet test Puva.Backend.slnx -c Release
set "result=%errorlevel%"
popd
exit /b %result%
