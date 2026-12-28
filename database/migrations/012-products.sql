CREATE TABLE dbo.Products (
 Id uniqueidentifier NOT NULL PRIMARY KEY,
 StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 Name nvarchar(160) NOT NULL,
 Sku varchar(64) NULL,
 Description nvarchar(2000) NOT NULL,
 IsActive bit NOT NULL DEFAULT 1,
 Version int NOT NULL DEFAULT 1,
 CreatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
 UpdatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME());
CREATE UNIQUE INDEX UX_Products_StoreSku ON dbo.Products(StoreId,Sku) WHERE Sku IS NOT NULL;
CREATE INDEX IX_Products_StoreName ON dbo.Products(StoreId,Name,Id);
CREATE TABLE dbo.ProductAudits (
 Id bigint IDENTITY PRIMARY KEY, StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 ProductId uniqueidentifier NOT NULL REFERENCES dbo.Products(Id),
 ActorAccountId uniqueidentifier NOT NULL REFERENCES dbo.LoginAccounts(Id),
 Action varchar(30) NOT NULL, BeforeJson nvarchar(max) NULL, AfterJson nvarchar(max) NOT NULL,
 TraceId nvarchar(100) NOT NULL, CreatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME());
GO
CREATE OR ALTER PROCEDURE dbo.StorePermissions_Require
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@PermissionCode varchar(60) AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.StorePermissions WHERE Code=@PermissionCode) THROW 50403,'Unknown permission.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships m JOIN dbo.LoginAccounts a ON a.Id=m.AccountId
 WHERE m.StoreId=@StoreId AND m.AccountId=@ActorAccountId AND m.IsActive=1 AND a.IsEnabled=1 AND a.IsSuperadmin=0
 AND (m.RoleCode='owner' OR EXISTS(SELECT 1 FROM OPENJSON(m.PermissionCodes) p WHERE p.value=@PermissionCode)))
 THROW 50403,'Permission required.',1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_List
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1,@PageSize int=20,
 @Search nvarchar(160)=NULL,@Active bit=NULL AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 IF @Page<1 OR @Page>1000000 OR @PageSize<1 OR @PageSize>100 THROW 50400,'Invalid pagination.',1;
 SELECT (SELECT JSON_QUERY(COALESCE((SELECT Id id,StoreId storeId,Name name,Sku sku,Description description,
 IsActive isActive,Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products
 WHERE StoreId=@StoreId AND (@Active IS NULL OR IsActive=@Active)
 AND (@Search IS NULL OR CHARINDEX(@Search,Name)>0 OR CHARINDEX(@Search,Sku)>0)
 ORDER BY Name,Id OFFSET ((@Page-1)*@PageSize) ROWS FETCH NEXT @PageSize ROWS ONLY
 FOR JSON PATH,INCLUDE_NULL_VALUES),'[]')) items,@Page page,@PageSize pageSize,
 (SELECT COUNT(*) FROM dbo.Products WHERE StoreId=@StoreId AND (@Active IS NULL OR IsActive=@Active)
 AND (@Search IS NULL OR CHARINDEX(@Search,Name)>0 OR CHARINDEX(@Search,Sku)>0)) totalCount
 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_Get @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Product not found.',1;
 SELECT (SELECT Id id,StoreId storeId,Name name,Sku sku,Description description,IsActive isActive,
 Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId
 FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_Save
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier=NULL,@Version int=NULL,
 @Name nvarchar(160),@Sku varchar(64)=NULL,@Description nvarchar(2000),@IsActive bit,@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.manage';
 IF NULLIF(TRIM(@Name),'') IS NULL OR @Description IS NULL OR @IsActive IS NULL THROW 50400,'Invalid product.',1;
 SET @Name=TRIM(@Name); SET @Sku=NULLIF(UPPER(TRIM(@Sku)),'');
 IF @Sku COLLATE Latin1_General_100_BIN2 LIKE '%[^A-Z0-9._-]%' THROW 50400,'Invalid SKU.',1;
 IF EXISTS(SELECT 1 FROM dbo.Products WHERE StoreId=@StoreId AND Sku=@Sku AND (@Id IS NULL OR Id<>@Id)) THROW 50409,'Duplicate SKU.',1;
 DECLARE @Before nvarchar(max)=NULL,@Action varchar(30)='product.created';
 IF @Id IS NULL
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.Products(Id,StoreId,Name,Sku,Description,IsActive) VALUES(@Id,@StoreId,@Name,@Sku,@Description,@IsActive);
 END
 ELSE
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Product not found.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND Version=@Version) THROW 50409,'Stale product.',1;
  SET @Before=(SELECT Name name,Sku sku,Description description,IsActive isActive,Version version FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
  SET @Action='product.updated';
  UPDATE dbo.Products SET Name=@Name,Sku=@Sku,Description=@Description,IsActive=@IsActive,Version=Version+1,UpdatedUtc=SYSUTCDATETIME() WHERE Id=@Id;
 END;
 DECLARE @After nvarchar(max)=(SELECT Id id,StoreId storeId,Name name,Sku sku,Description description,IsActive isActive,
 Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.ProductAudits(StoreId,ProductId,ActorAccountId,Action,BeforeJson,AfterJson,TraceId)
 VALUES(@StoreId,@Id,@ActorAccountId,@Action,@Before,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;
