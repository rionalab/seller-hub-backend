CREATE TABLE dbo.ProductCategories (
 Id uniqueidentifier PRIMARY KEY, StoreId uniqueidentifier NOT NULL REFERENCES dbo.Stores(Id),
 Name nvarchar(160) NOT NULL, IsActive bit NOT NULL, Version int NOT NULL,
 UNIQUE(StoreId,Id), UNIQUE(StoreId,Name)
);
ALTER TABLE dbo.Products ADD CategoryId uniqueidentifier NULL;
ALTER TABLE dbo.Products ADD FOREIGN KEY(StoreId,CategoryId) REFERENCES dbo.ProductCategories(StoreId,Id);
GO
CREATE OR ALTER PROCEDURE dbo.ProductCategories_List @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 SELECT (SELECT Id id,Name name,IsActive isActive,Version version FROM dbo.ProductCategories WHERE StoreId=@StoreId ORDER BY Name FOR JSON PATH) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.ProductCategories_Save @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier,@Name nvarchar(160),@IsActive bit,@Version int AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.manage';
 IF NULLIF(TRIM(@Name),'') IS NULL OR @IsActive IS NULL THROW 50400,'Invalid category.',1;
 IF @Id IS NULL
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.ProductCategories VALUES(@Id,@StoreId,TRIM(@Name),@IsActive,1);
 END
 ELSE BEGIN
  IF NOT EXISTS(SELECT 1 FROM dbo.ProductCategories WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Category not found.',1;
  UPDATE dbo.ProductCategories SET Name=TRIM(@Name),IsActive=@IsActive,Version=Version+1 WHERE Id=@Id AND StoreId=@StoreId AND Version=@Version;
  IF @@ROWCOUNT=0 THROW 50409,'Stale category.',1;
 END;
 DECLARE @Result nvarchar(max)=(SELECT Id id,Name name,IsActive isActive,Version version FROM dbo.ProductCategories WHERE Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 COMMIT;
 SELECT @Result Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_List
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1,@PageSize int=20,
 @Search nvarchar(160)=NULL,@Active bit=NULL AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 IF @Page<1 OR @Page>1000000 OR @PageSize<1 OR @PageSize>100 THROW 50400,'Invalid pagination.',1;
 SELECT (SELECT JSON_QUERY(COALESCE((SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,Description description,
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
 SELECT (SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,Description description,IsActive isActive,
 Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId
 FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_Save
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier=NULL,@Version int=NULL,
 @Name nvarchar(160),@Sku varchar(64)=NULL,@Description nvarchar(2000),@IsActive bit,@TraceId nvarchar(100),@CategoryId uniqueidentifier=NULL,@SetCategory bit=0 AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.manage';
 IF NULLIF(TRIM(@Name),'') IS NULL OR @Description IS NULL OR @IsActive IS NULL THROW 50400,'Invalid product.',1;
 IF @SetCategory=0 SELECT @CategoryId=CategoryId FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId;
 IF @CategoryId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.ProductCategories WHERE Id=@CategoryId AND StoreId=@StoreId AND (IsActive=1 OR EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId AND CategoryId=@CategoryId))) THROW 50400,'Invalid category.',1;
 SET @Name=TRIM(@Name); SET @Sku=NULLIF(UPPER(TRIM(@Sku)),'');
 IF @Sku COLLATE Latin1_General_100_BIN2 LIKE '%[^A-Z0-9._-]%' THROW 50400,'Invalid SKU.',1;
 IF EXISTS(SELECT 1 FROM dbo.Products WHERE StoreId=@StoreId AND Sku=@Sku AND (@Id IS NULL OR Id<>@Id)) THROW 50409,'Duplicate SKU.',1;
 DECLARE @Before nvarchar(max)=NULL,@Action varchar(30)='product.created';
 IF @Id IS NULL
 BEGIN
  SET @Id=NEWID();
  INSERT dbo.Products(Id,StoreId,CategoryId,Name,Sku,Description,IsActive) VALUES(@Id,@StoreId,@CategoryId,@Name,@Sku,@Description,@IsActive);
 END
 ELSE
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Product not found.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND Version=@Version) THROW 50409,'Stale product.',1;
  SET @Before=(SELECT Name name,Sku sku,CategoryId categoryId,Description description,IsActive isActive,Version version FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
  SET @Action='product.updated';
  UPDATE dbo.Products SET CategoryId=@CategoryId,Name=@Name,Sku=@Sku,Description=@Description,IsActive=@IsActive,Version=Version+1,UpdatedUtc=SYSUTCDATETIME() WHERE Id=@Id;
 END;
 DECLARE @After nvarchar(max)=(SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,Description description,IsActive isActive,
 Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.ProductAudits(StoreId,ProductId,ActorAccountId,Action,BeforeJson,AfterJson,TraceId)
 VALUES(@StoreId,@Id,@ActorAccountId,@Action,@Before,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;

