CREATE PROCEDURE dbo.LoginSessions_Create @AccountId uniqueidentifier, @TokenHash binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.LoginSessions(TokenHash,AccountId,ExpiresUtc) VALUES (@TokenHash,@AccountId,DATEADD(hour,8,SYSUTCDATETIME()));
END;
