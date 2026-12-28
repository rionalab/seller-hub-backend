CREATE OR ALTER PROCEDURE dbo.StoreInvitations_List @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1 AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 SELECT (SELECT JSON_QUERY((SELECT Id id,Email email,RoleCode roleCode,JSON_QUERY(PermissionCodes) permissionCodes,
 ExpiresUtc expiresUtc,CASE WHEN Status='pending' AND ExpiresUtc<=SYSUTCDATETIME() THEN 'expired' ELSE Status END status,Version version
 FROM dbo.StoreInvitations WHERE StoreId=@StoreId ORDER BY ExpiresUtc DESC,Id
 OFFSET ((@Page-1)*50) ROWS FETCH NEXT 50 ROWS ONLY FOR JSON PATH)) items,
 (SELECT COUNT(*) FROM dbo.StoreInvitations WHERE StoreId=@StoreId) total FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreInvitations_Save
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier=NULL,@Version int=NULL,
 @Email nvarchar(254)=NULL,@RoleCode varchar(20)=NULL,@PermissionCodes nvarchar(max)=NULL,@TokenHash binary(32),@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1)
 THROW 50403,'Owner required.',1;
 IF @Id IS NULL
 BEGIN
  EXEC dbo.StorePermissions_Validate @RoleCode,@PermissionCodes;
  IF EXISTS(SELECT 1 FROM dbo.StoreMemberships m JOIN dbo.LoginAccounts a ON a.Id=m.AccountId WHERE m.StoreId=@StoreId AND m.IsActive=1 AND a.Email=@Email)
   THROW 50409,'Account already has membership.',1;
  IF EXISTS(SELECT 1 FROM dbo.StoreInvitations WHERE StoreId=@StoreId AND Email=@Email AND Status='pending') THROW 50409,'Resend existing invitation.',1;
  IF EXISTS(SELECT 1 FROM dbo.LoginAccounts WHERE Email=@Email AND IsSuperadmin=1) THROW 50400,'Cannot invite this account.',1;
  SET @Id=NEWID();
  INSERT dbo.StoreInvitations(Id,StoreId,Email,RoleCode,PermissionCodes,TokenHash,ExpiresUtc,Status,InvitedBy)
  VALUES(@Id,@StoreId,@Email,@RoleCode,@PermissionCodes,@TokenHash,DATEADD(hour,24,SYSUTCDATETIME()),'pending',@ActorAccountId);
 END
 ELSE
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM dbo.StoreInvitations WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Invitation not found.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.StoreInvitations WHERE Id=@Id AND Status='pending' AND Version=@Version) THROW 50409,'Refresh stale invitation.',1;
  UPDATE dbo.StoreInvitations SET TokenHash=@TokenHash,ExpiresUtc=DATEADD(hour,24,SYSUTCDATETIME()),Version=Version+1,InvitedBy=@ActorAccountId WHERE Id=@Id;
 END;
 DECLARE @After nvarchar(max)=(SELECT Id id,StoreId storeId,Email email,RoleCode roleCode,JSON_QUERY(PermissionCodes) permissionCodes,ExpiresUtc expiresUtc,Status status,Version version FROM dbo.StoreInvitations WHERE Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.StoreAccessAudits(StoreId,ActorAccountId,TargetId,Action,AfterJson,TraceId)
 VALUES(@StoreId,@ActorAccountId,@Id,CASE WHEN @Version IS NULL THEN 'invitation.created' ELSE 'invitation.resent' END,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreInvitations_Revoke @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier,@Version int,@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@ActorAccountId AND RoleCode='owner' AND IsActive=1) THROW 50403,'Owner required.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreInvitations WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Invitation not found.',1;
 UPDATE dbo.StoreInvitations SET Status='revoked',Version=Version+1 WHERE Id=@Id AND Version=@Version AND Status='pending';
 IF @@ROWCOUNT=0 THROW 50409,'Refresh stale invitation.',1;
 INSERT dbo.StoreAccessAudits(StoreId,ActorAccountId,TargetId,Action,TraceId) VALUES(@StoreId,@ActorAccountId,@Id,'invitation.revoked',@TraceId);
 COMMIT;
 SELECT '{"status":"revoked"}' Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreInvitations_Preview @TokenHash binary(32) AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreInvitations WHERE TokenHash=@TokenHash AND Status='pending' AND ExpiresUtc>SYSUTCDATETIME())
 THROW 50410,'Invitation unavailable.',1;
 SELECT (SELECT i.Email email,s.Name storeName,i.RoleCode roleCode,i.ExpiresUtc expiresUtc,
 CAST(CASE WHEN EXISTS(SELECT 1 FROM dbo.LoginAccounts WHERE Email=i.Email) THEN 1 ELSE 0 END AS bit) existingAccount
 FROM dbo.StoreInvitations i JOIN dbo.Stores s ON s.Id=i.StoreId WHERE i.TokenHash=@TokenHash FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.StoreInvitations_Accept @TokenHash binary(32),@ActorAccountId uniqueidentifier=NULL,
 @Name nvarchar(120)=NULL,@PasswordHash nvarchar(512)=NULL,@SessionTokenHash binary(32),@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @StoreId uniqueidentifier,@Id uniqueidentifier,@Email nvarchar(254),@RoleCode varchar(20),@Permissions nvarchar(max),@InvitedBy uniqueidentifier,@Locked uniqueidentifier;
 SELECT @StoreId=StoreId FROM dbo.StoreInvitations WHERE TokenHash=@TokenHash;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 SELECT @Id=Id,@Email=Email,@RoleCode=RoleCode,@Permissions=PermissionCodes,@InvitedBy=InvitedBy
 FROM dbo.StoreInvitations WITH(UPDLOCK,HOLDLOCK) WHERE TokenHash=@TokenHash AND Status='pending' AND ExpiresUtc>SYSUTCDATETIME();
 IF @Id IS NULL THROW 50410,'Invitation unavailable.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@InvitedBy AND RoleCode='owner' AND IsActive=1) THROW 50410,'Invitation unavailable.',1;
 EXEC dbo.StorePermissions_Validate @RoleCode,@Permissions;
 DECLARE @AccountId uniqueidentifier;
 SELECT @AccountId=Id FROM dbo.LoginAccounts WITH(UPDLOCK,HOLDLOCK) WHERE Email=@Email;
 IF @AccountId IS NOT NULL
 BEGIN
  IF @ActorAccountId IS NULL THROW 50401,'Login required for existing account.',1;
  IF @ActorAccountId<>@AccountId OR NOT EXISTS(SELECT 1 FROM dbo.LoginAccounts WHERE Id=@AccountId AND IsEnabled=1 AND IsSuperadmin=0) THROW 50403,'Invitation email mismatch.',1;
 END
 ELSE
 BEGIN
  IF @ActorAccountId IS NOT NULL THROW 50403,'Invitation email mismatch.',1;
  IF NULLIF(TRIM(@Name),'') IS NULL OR @PasswordHash IS NULL THROW 50400,'Name and password required.',1;
  SET @AccountId=NEWID();
  INSERT dbo.LoginAccounts(Id,Email,PasswordHash,DisplayName,EmailVerifiedUtc) VALUES(@AccountId,@Email,@PasswordHash,TRIM(@Name),SYSUTCDATETIME());
 END;
 IF EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@AccountId AND IsActive=1) THROW 50409,'Already a member.',1;
 DECLARE @MembershipId uniqueidentifier;
 SELECT @MembershipId=Id FROM dbo.StoreMemberships WHERE StoreId=@StoreId AND AccountId=@AccountId;
 IF @MembershipId IS NULL
 BEGIN
  SET @MembershipId=NEWID();
  INSERT dbo.StoreMemberships(Id,StoreId,AccountId,RoleCode,PermissionCodes) VALUES(@MembershipId,@StoreId,@AccountId,@RoleCode,@Permissions);
 END
 ELSE UPDATE dbo.StoreMemberships SET IsActive=1,RoleCode=@RoleCode,PermissionCodes=@Permissions,Version=Version+1 WHERE Id=@MembershipId;
 UPDATE dbo.LoginAccounts SET EmailVerifiedUtc=COALESCE(EmailVerifiedUtc,SYSUTCDATETIME()) WHERE Id=@AccountId;
 UPDATE dbo.StoreInvitations SET Status='accepted',Version=Version+1 WHERE Id=@Id;
 INSERT dbo.LoginSessions(TokenHash,AccountId,ExpiresUtc) VALUES(@SessionTokenHash,@AccountId,DATEADD(hour,8,SYSUTCDATETIME()));
 INSERT dbo.StoreAccessAudits(StoreId,ActorAccountId,TargetId,Action,AfterJson,TraceId)
 VALUES(@StoreId,@AccountId,@MembershipId,'invitation.accepted',
 (SELECT @RoleCode roleCode,JSON_QUERY(@Permissions) permissionCodes FOR JSON PATH,WITHOUT_ARRAY_WRAPPER),@TraceId);
 COMMIT;
 SELECT (SELECT @StoreId storeId,@MembershipId membershipId,@RoleCode roleCode FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
