CREATE PROCEDURE dbo.LoginAccounts_Find @Email nvarchar(254)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Email, PasswordHash, IsSuperadmin FROM dbo.LoginAccounts WHERE Email=@Email AND IsEnabled=1;
END;
