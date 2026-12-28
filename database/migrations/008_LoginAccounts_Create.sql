CREATE PROCEDURE dbo.LoginAccounts_Create @Email nvarchar(254), @PasswordHash nvarchar(512), @IsSuperadmin bit
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.LoginAccounts(Email,PasswordHash,IsSuperadmin) VALUES (@Email,@PasswordHash,@IsSuperadmin);
END;
