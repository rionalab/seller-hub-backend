-- FOR JSON scalar subqueries can be NULL for empty sets. Keep array contracts stable.
CREATE OR ALTER PROCEDURE dbo.Stores_List @ActorAccountId uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 SELECT COALESCE((SELECT s.Id id,s.Name name,m.RoleCode roleCode,m.Id membershipId,
 JSON_QUERY(m.PermissionCodes) permissionCodes FROM dbo.Stores s JOIN dbo.StoreMemberships m ON m.StoreId=s.Id
 JOIN dbo.LoginAccounts a ON a.Id=m.AccountId AND a.IsEnabled=1 AND a.IsSuperadmin=0
 WHERE m.AccountId=@ActorAccountId AND m.IsActive=1 ORDER BY s.Name,s.Id FOR JSON PATH),'[]') AS Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreMemberships_List @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1 AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 SELECT (SELECT JSON_QUERY(COALESCE((SELECT m.Id id,a.Email email,m.RoleCode roleCode,m.Version version,JSON_QUERY(m.PermissionCodes) permissionCodes
 FROM dbo.StoreMemberships m JOIN dbo.LoginAccounts a ON a.Id=m.AccountId WHERE m.StoreId=@StoreId AND m.IsActive=1
 ORDER BY a.Email OFFSET ((@Page-1)*50) ROWS FETCH NEXT 50 ROWS ONLY FOR JSON PATH),'[]')) items,
 (SELECT COUNT(*) FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND IsActive=1) total FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreInvitations_List @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1 AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 SELECT (SELECT JSON_QUERY(COALESCE((SELECT Id id,Email email,RoleCode roleCode,JSON_QUERY(PermissionCodes) permissionCodes,
 ExpiresUtc expiresUtc,CASE WHEN Status='pending' AND ExpiresUtc<=SYSUTCDATETIME() THEN 'expired' ELSE Status END status,Version version
 FROM dbo.StoreInvitations WHERE StoreId=@StoreId ORDER BY ExpiresUtc DESC,Id
 OFFSET ((@Page-1)*50) ROWS FETCH NEXT 50 ROWS ONLY FOR JSON PATH),'[]')) items,
 (SELECT COUNT(*) FROM dbo.StoreInvitations WHERE StoreId=@StoreId) total FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
