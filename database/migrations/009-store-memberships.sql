ALTER TABLE dbo.LoginAccounts ADD DisplayName nvarchar(120) NULL, EmailVerifiedUtc datetime2 NULL;
GO
CREATE OR ALTER PROCEDURE dbo.LoginSessions_Read @TokenHash binary(32) AS
BEGIN
 SET NOCOUNT ON;
 SELECT a.Email,a.IsSuperadmin,a.Id AS AccountId FROM dbo.LoginSessions s
 JOIN dbo.LoginAccounts a ON a.Id=s.AccountId
 WHERE s.TokenHash=@TokenHash AND s.ExpiresUtc>SYSUTCDATETIME() AND a.IsEnabled=1;
END;
GO
CREATE TABLE dbo.Stores (
 Id uniqueidentifier NOT NULL PRIMARY KEY, Name nvarchar(120) NOT NULL,
 CreatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME());
CREATE TABLE dbo.StorePermissions (
 Code varchar(60) NOT NULL PRIMARY KEY, Label nvarchar(120) NOT NULL,
 StaffDefault bit NOT NULL, ManagerDefault bit NOT NULL);
INSERT dbo.StorePermissions VALUES
 ('products.read',N'Lihat produk',1,1),('products.manage',N'Kelola produk dan harga',0,1),
 ('inventory.manage',N'Kelola stok',0,1),('orders.read',N'Lihat pesanan',1,1),
 ('orders.manage',N'Proses pesanan',1,1),('payments.confirm',N'Konfirmasi pembayaran manual',0,0),
 ('shipping.manage',N'Kelola pengiriman',0,0);
CREATE TABLE dbo.StoreMemberships (
 Id uniqueidentifier NOT NULL PRIMARY KEY, StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 AccountId uniqueidentifier NOT NULL REFERENCES dbo.LoginAccounts(Id),
 RoleCode varchar(20) NOT NULL CHECK(RoleCode IN ('owner','manager','staff')),
 PermissionCodes nvarchar(max) NOT NULL CHECK(ISJSON(PermissionCodes)=1),
 IsActive bit NOT NULL DEFAULT 1, Version int NOT NULL DEFAULT 1,
 CONSTRAINT UQ_StoreMemberships_Account UNIQUE(StoreId,AccountId));
CREATE UNIQUE INDEX UX_StoreMemberships_Owner ON dbo.StoreMemberships(StoreId) WHERE RoleCode='owner' AND IsActive=1;
CREATE TABLE dbo.StoreInvitations (
 Id uniqueidentifier NOT NULL PRIMARY KEY, StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 Email nvarchar(254) NOT NULL, RoleCode varchar(20) NOT NULL CHECK(RoleCode IN ('manager','staff')),
 PermissionCodes nvarchar(max) NOT NULL CHECK(ISJSON(PermissionCodes)=1),
 TokenHash binary(32) NOT NULL UNIQUE, ExpiresUtc datetime2 NOT NULL,
 Status varchar(20) NOT NULL CHECK(Status IN ('pending','accepted','revoked')),
 InvitedBy uniqueidentifier NOT NULL REFERENCES dbo.LoginAccounts(Id), Version int NOT NULL DEFAULT 1);
CREATE UNIQUE INDEX UX_StoreInvitations_Pending ON dbo.StoreInvitations(StoreId,Email) WHERE Status='pending';
CREATE TABLE dbo.StoreAccessAudits (
 Id bigint IDENTITY PRIMARY KEY, StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 ActorAccountId uniqueidentifier NOT NULL REFERENCES dbo.LoginAccounts(Id), TargetId uniqueidentifier NOT NULL,
 Action varchar(60) NOT NULL, BeforeJson nvarchar(max) NULL, AfterJson nvarchar(max) NULL,
 TraceId nvarchar(100) NOT NULL, CreatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME());
GO
CREATE OR ALTER PROCEDURE dbo.StorePermissions_Validate @RoleCode varchar(20),@PermissionCodes nvarchar(max) AS
BEGIN
 SET NOCOUNT ON;
 IF @RoleCode NOT IN ('manager','staff') OR @RoleCode IS NULL OR @PermissionCodes IS NULL
 OR ISJSON(@PermissionCodes)<>1 OR LEFT(LTRIM(@PermissionCodes),1)<>'[' THROW 50400,'Invalid role or permissions.',1;
 IF EXISTS(SELECT 1 FROM OPENJSON(@PermissionCodes) j LEFT JOIN dbo.StorePermissions p ON p.Code=j.value
 WHERE j.type<>1 OR p.Code IS NULL) THROW 50400,'Permission cannot be delegated.',1;
 IF EXISTS(SELECT value FROM OPENJSON(@PermissionCodes) GROUP BY value HAVING COUNT(*)>1)
 THROW 50400,'Duplicate permission.',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Stores_List @ActorAccountId uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 SELECT (SELECT s.Id id,s.Name name,m.RoleCode roleCode,m.Id membershipId,
 JSON_QUERY(m.PermissionCodes) permissionCodes FROM dbo.Stores s JOIN dbo.StoreMemberships m ON m.StoreId=s.Id
 JOIN dbo.LoginAccounts a ON a.Id=m.AccountId AND a.IsEnabled=1 AND a.IsSuperadmin=0
 WHERE m.AccountId=@ActorAccountId AND m.IsActive=1 ORDER BY s.Name,s.Id FOR JSON PATH) AS Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Stores_Create @ActorAccountId uniqueidentifier,@Name nvarchar(120),@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 IF NULLIF(TRIM(@Name),'') IS NULL THROW 50400,'Store name required.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.LoginAccounts WHERE Id=@ActorAccountId AND IsEnabled=1 AND IsSuperadmin=0)
 THROW 50403,'Seller account required.',1;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Id uniqueidentifier=NEWID(),@MembershipId uniqueidentifier=NEWID();
 INSERT dbo.Stores(Id,Name) VALUES(@Id,TRIM(@Name));
 INSERT dbo.StoreMemberships(Id,StoreId,AccountId,RoleCode,PermissionCodes) VALUES(@MembershipId,@Id,@ActorAccountId,'owner','[]');
 INSERT dbo.StoreAccessAudits(StoreId,ActorAccountId,TargetId,Action,AfterJson,TraceId)
 VALUES(@Id,@ActorAccountId,@MembershipId,'store.created',N'{"roleCode":"owner"}',@TraceId);
 COMMIT;
 SELECT (SELECT @Id id,TRIM(@Name) name,'owner' roleCode,@MembershipId membershipId,JSON_QUERY('[]') permissionCodes FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreMemberships_Access @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships m JOIN dbo.LoginAccounts a ON a.Id=m.AccountId
 WHERE m.StoreId=@StoreId AND m.AccountId=@ActorAccountId AND m.IsActive=1 AND a.IsEnabled=1 AND a.IsSuperadmin=0)
 THROW 50403,'No store access.',1;
 SELECT (SELECT m.Id membershipId,m.RoleCode roleCode,m.Version version,JSON_QUERY(m.PermissionCodes) permissionCodes,
 JSON_QUERY((SELECT Code code,Label label,StaffDefault staffDefault,ManagerDefault managerDefault FROM dbo.StorePermissions ORDER BY Code FOR JSON PATH)) catalog
 FROM dbo.StoreMemberships m WHERE m.StoreId=@StoreId AND m.AccountId=@ActorAccountId AND m.IsActive=1
 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreMemberships_List @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1 AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 SELECT (SELECT JSON_QUERY((SELECT m.Id id,a.Email email,m.RoleCode roleCode,m.Version version,JSON_QUERY(m.PermissionCodes) permissionCodes
 FROM dbo.StoreMemberships m JOIN dbo.LoginAccounts a ON a.Id=m.AccountId WHERE m.StoreId=@StoreId AND m.IsActive=1
 ORDER BY a.Email OFFSET ((@Page-1)*50) ROWS FETCH NEXT 50 ROWS ONLY FOR JSON PATH)) items,
 (SELECT COUNT(*) FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND IsActive=1) total FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreMemberships_Change
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier,@Version int,@RoleCode varchar(20)=NULL,
 @PermissionCodes nvarchar(max)=NULL,@Revoke bit=0,@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE Id=@Id AND StoreId=@StoreId AND IsActive=1) THROW 50404,'Membership not found.',1;
 IF EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE Id=@Id AND RoleCode='owner') THROW 50409,'Owner cannot be changed or revoked.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE Id=@Id AND Version=@Version) THROW 50409,'Refresh stale membership.',1;
 IF @Revoke=0 EXEC dbo.StorePermissions_Validate @RoleCode,@PermissionCodes;
 DECLARE @Before nvarchar(max)=(SELECT RoleCode roleCode,JSON_QUERY(PermissionCodes) permissionCodes FROM dbo.StoreMemberships WHERE Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 UPDATE dbo.StoreMemberships SET IsActive=CASE WHEN @Revoke=1 THEN 0 ELSE 1 END,
 RoleCode=CASE WHEN @Revoke=1 THEN RoleCode ELSE @RoleCode END,
 PermissionCodes=CASE WHEN @Revoke=1 THEN PermissionCodes ELSE @PermissionCodes END,Version=Version+1 WHERE Id=@Id;
 DECLARE @After nvarchar(max)=(SELECT Id id,RoleCode roleCode,JSON_QUERY(PermissionCodes) permissionCodes,Version version,IsActive isActive FROM dbo.StoreMemberships WHERE Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.StoreAccessAudits(StoreId,ActorAccountId,TargetId,Action,BeforeJson,AfterJson,TraceId)
 VALUES(@StoreId,@ActorAccountId,@Id,CASE WHEN @Revoke=1 THEN 'membership.revoked' ELSE 'membership.updated' END,@Before,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
