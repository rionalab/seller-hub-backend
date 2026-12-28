CREATE PROCEDURE dbo.LoginSessions_Delete @TokenHash binary(32)
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.LoginSessions WHERE TokenHash=@TokenHash;
END;
