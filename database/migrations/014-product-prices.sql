ALTER TABLE dbo.Products ADD UnitPrice int NULL, Variants nvarchar(max) NOT NULL DEFAULT '[]',
 MinPrice int NULL, MaxPrice int NULL;
GO
CREATE OR ALTER PROCEDURE dbo.ProductPrices_Get @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Missing product.',1;
 SELECT (SELECT Version version,UnitPrice price,JSON_QUERY(Variants) variants FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER) Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.ProductPrices_Save @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Id uniqueidentifier,
 @Version int,@Price int,@Variants nvarchar(max),@TraceId nvarchar(100) AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @Locked uniqueidentifier,@Before nvarchar(max),@After nvarchar(max),@Min int,@Max int;
 SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@StoreId;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.manage';
 IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND StoreId=@StoreId) THROW 50404,'Missing product.',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.Products WHERE Id=@Id AND Version=@Version) THROW 50409,'Stale price.',1;
 DECLARE @Rows TABLE(Name nvarchar(100),Price int,IsActive bit);
 INSERT @Rows SELECT name,price,isActive FROM OPENJSON(@Variants) WITH(name nvarchar(100),price int,isActive bit);
 IF EXISTS(SELECT 1 FROM @Rows)
 BEGIN
  IF @Price IS NOT NULL OR EXISTS(SELECT 1 FROM @Rows WHERE NULLIF(TRIM(Name),'') IS NULL OR Price IS NULL OR Price<=0 OR IsActive IS NULL)
   OR EXISTS(SELECT Name FROM @Rows GROUP BY Name HAVING COUNT(*)>1) THROW 50400,'Invalid variants.',1;
  SELECT @Min=MIN(Price),@Max=MAX(Price) FROM @Rows WHERE IsActive=1;
 END
 ELSE BEGIN
  IF @Price IS NULL OR @Price<=0 THROW 50400,'Invalid price.',1;
  SELECT @Min=@Price,@Max=@Price;
 END;
 SELECT @Before=(SELECT UnitPrice price,JSON_QUERY(Variants) variants,Version version FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
 UPDATE dbo.Products SET UnitPrice=@Price,Variants=@Variants,MinPrice=@Min,MaxPrice=@Max,Version=Version+1,UpdatedUtc=SYSUTCDATETIME() WHERE Id=@Id;
 SELECT @After=(SELECT UnitPrice price,JSON_QUERY(Variants) variants,Version version FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.ProductAudits(StoreId,ProductId,ActorAccountId,Action,BeforeJson,AfterJson,TraceId) VALUES(@StoreId,@Id,@ActorAccountId,'product.priced',@Before,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Products_List
 @ActorAccountId uniqueidentifier,@StoreId uniqueidentifier,@Page int=1,@PageSize int=20,
 @Search nvarchar(160)=NULL,@Active bit=NULL AS
BEGIN
 SET NOCOUNT ON;
 EXEC dbo.StorePermissions_Require @ActorAccountId,@StoreId,'products.read';
 IF @Page<1 OR @Page>1000000 OR @PageSize<1 OR @PageSize>100 THROW 50400,'Invalid pagination.',1;
 SELECT (SELECT JSON_QUERY(COALESCE((SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,MinPrice minPrice,MaxPrice maxPrice,Description description,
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
 SELECT (SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,MinPrice minPrice,MaxPrice maxPrice,Description description,IsActive isActive,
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
  SET @Before=(SELECT Name name,Sku sku,CategoryId categoryId,MinPrice minPrice,MaxPrice maxPrice,Description description,IsActive isActive,Version version FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
  SET @Action='product.updated';
  UPDATE dbo.Products SET CategoryId=@CategoryId,Name=@Name,Sku=@Sku,Description=@Description,IsActive=@IsActive,Version=Version+1,UpdatedUtc=SYSUTCDATETIME() WHERE Id=@Id;
 END;
 DECLARE @After nvarchar(max)=(SELECT Id id,StoreId storeId,Name name,Sku sku,CategoryId categoryId,MinPrice minPrice,MaxPrice maxPrice,Description description,IsActive isActive,
 Version version,CreatedUtc createdUtc,UpdatedUtc updatedUtc FROM dbo.Products WHERE Id=@Id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER);
 INSERT dbo.ProductAudits(StoreId,ProductId,ActorAccountId,Action,BeforeJson,AfterJson,TraceId)
 VALUES(@StoreId,@Id,@ActorAccountId,@Action,@Before,@After,@TraceId);
 COMMIT;
 SELECT @After Json;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH
END;


