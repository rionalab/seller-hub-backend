alter PROCEDURE dbo.SystemChecks_Get AS BEGIN
SET
    NOCOUNT ON;

SELECT
    CAST('healthy' AS nvarchar(20)) AS Status2,
    SYSUTCDATETIME() AS CheckedAtUtc;

END;