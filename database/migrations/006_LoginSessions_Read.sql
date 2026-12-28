CREATE PROCEDURE dbo.LoginSessions_Read @TokenHash binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.Email,a.IsSuperadmin FROM dbo.LoginSessions s JOIN dbo.LoginAccounts a ON a.Id=s.AccountId WHERE s.TokenHash=@TokenHash AND s.ExpiresUtc>SYSUTCDATETIME() AND a.IsEnabled=1;
END;
