@echo off
setlocal
set "ConnectionStrings__Backend=Server=(localdb)\MSSQLLocalDB;Database=SellerHubLocal;Integrated Security=true;TrustServerCertificate=true"
set "Authentication__Authority=https://localhost:5081"
set "Authentication__Audience=SellerHubLocal"
call "%~dp0run.bat"
exit /b %errorlevel%
