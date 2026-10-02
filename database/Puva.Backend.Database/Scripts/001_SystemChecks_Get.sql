CREATE PROCEDURE dbo.SystemChecks_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST('healthy' AS nvarchar(20)) AS Status, SYSUTCDATETIME() AS CheckedAtUtc;
END;
