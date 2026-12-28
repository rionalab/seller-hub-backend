CREATE TABLE dbo.StockAttributes (
 Id uniqueidentifier PRIMARY KEY, Name nvarchar(100) NOT NULL UNIQUE,
 Kind varchar(10) NOT NULL, Choices nvarchar(max) NOT NULL, Active bit NOT NULL, Version int NOT NULL
);
CREATE TABLE dbo.StoreStockAttributes (
 StoreId uniqueidentifier REFERENCES dbo.Stores(Id), AttributeId uniqueidentifier REFERENCES dbo.StockAttributes(Id),
 Enabled bit NOT NULL, PRIMARY KEY(StoreId,AttributeId)
);
CREATE TABLE dbo.ProductStockValues (
 StoreId uniqueidentifier NOT NULL, ProductId uniqueidentifier REFERENCES dbo.Products(Id),
 AttributeId uniqueidentifier NOT NULL, Value nvarchar(500) NOT NULL,
 PRIMARY KEY(ProductId,AttributeId), FOREIGN KEY(StoreId,AttributeId) REFERENCES dbo.StoreStockAttributes(StoreId,AttributeId)
);
GO
CREATE OR ALTER PROCEDURE dbo.StockAttributes_Execute
 @Actor uniqueidentifier,@Operation varchar(15),@Store uniqueidentifier=NULL,@Product uniqueidentifier=NULL,
 @Id uniqueidentifier=NULL,@Name nvarchar(100)=NULL,@Kind varchar(10)=NULL,@Choices nvarchar(max)=NULL,
 @Flag bit=NULL,@Version int=NULL,@Value nvarchar(500)=NULL AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @Result nvarchar(max),@Locked uniqueidentifier;
 IF @Operation IN ('admin-list','create','edit')
 BEGIN
  IF NOT EXISTS(SELECT 1 FROM dbo.LoginAccounts WHERE Id=@Actor AND IsEnabled=1 AND IsSuperadmin=1) THROW 50403,'Admin required.',1;
  IF @Operation<>'admin-list'
  BEGIN
   IF @Kind NOT IN ('text','number','date','boolean','choice') OR NULLIF(TRIM(@Name),'') IS NULL OR @Flag IS NULL THROW 50400,'Invalid definition.',1;
   IF (@Kind='choice' AND NOT EXISTS(SELECT 1 FROM OPENJSON(@Choices))) OR (@Kind<>'choice' AND EXISTS(SELECT 1 FROM OPENJSON(@Choices))) THROW 50400,'Invalid choices.',1;
   IF @Operation='create'
   BEGIN
    SET @Id=NEWID();
    INSERT dbo.StockAttributes VALUES(@Id,TRIM(@Name),@Kind,@Choices,@Flag,1);
   END
   ELSE BEGIN
    SELECT @Locked=Id FROM dbo.StockAttributes WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id;
    IF @Locked IS NULL THROW 50404,'Unknown attribute.',1;
    IF EXISTS(SELECT 1 FROM dbo.ProductStockValues WHERE AttributeId=@Id) AND EXISTS(SELECT 1 FROM dbo.StockAttributes WHERE Id=@Id AND Kind<>@Kind) THROW 50409,'Attribute type in use.',1;
    UPDATE dbo.StockAttributes SET Name=TRIM(@Name),Kind=@Kind,Choices=@Choices,Active=@Flag,Version=Version+1 WHERE Id=@Id AND Version=@Version;
    IF @@ROWCOUNT=0 THROW 50409,'Stale definition.',1;
   END
  END
 END
 ELSE BEGIN
  SELECT @Locked=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Store;
  EXEC dbo.StorePermissions_Require @Actor,@Store,'inventory.manage';
  IF @Operation IN ('store-list','select') AND NOT EXISTS(SELECT 1 FROM dbo.StoreMemberships WHERE StoreId=@Store AND AccountId=@Actor AND IsActive=1 AND RoleCode='owner') THROW 50403,'Owner required.',1;
  IF @Operation='select'
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM dbo.StockAttributes WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND (Active=1 OR @Flag=0)) THROW 50400,'Unavailable attribute.',1;
   UPDATE dbo.StoreStockAttributes SET Enabled=@Flag WHERE StoreId=@Store AND AttributeId=@Id;
   IF @@ROWCOUNT=0 INSERT dbo.StoreStockAttributes VALUES(@Store,@Id,@Flag);
  END
  IF @Operation IN ('values','write') AND NOT EXISTS(SELECT 1 FROM dbo.Products WHERE StoreId=@Store AND Id=@Product) THROW 50404,'Unknown product.',1;
  IF @Operation='write'
  BEGIN
   SELECT @Kind=a.Kind,@Choices=a.Choices FROM dbo.StockAttributes a WITH(UPDLOCK,HOLDLOCK) JOIN dbo.StoreStockAttributes s ON s.AttributeId=a.Id WHERE a.Id=@Id AND s.StoreId=@Store AND a.Active=1 AND s.Enabled=1;
   IF @Kind IS NULL THROW 50403,'Unavailable attribute.',1;
   IF @Value IS NOT NULL AND ((@Kind='number' AND TRY_CONVERT(decimal(28,8),@Value) IS NULL) OR (@Kind='date' AND (TRY_CONVERT(date,@Value,23) IS NULL OR LEN(@Value)<>10)) OR (@Kind='boolean' AND @Value NOT IN ('true','false')) OR (@Kind='choice' AND NOT EXISTS(SELECT 1 FROM OPENJSON(@Choices) WHERE value=@Value))) THROW 50400,'Invalid value.',1;
   DELETE dbo.ProductStockValues WHERE ProductId=@Product AND AttributeId=@Id;
   IF @Value IS NOT NULL INSERT dbo.ProductStockValues VALUES(@Store,@Product,@Id,@Value);
  END
 END
 IF @Operation='products' SELECT @Result=(SELECT Id id,Name name FROM dbo.Products WHERE StoreId=@Store ORDER BY Name FOR JSON PATH);
 ELSE SELECT @Result=(SELECT a.Id id,a.Name name,a.Kind kind,JSON_QUERY(a.Choices) choices,a.Active active,a.Version version,ISNULL(s.Enabled,0) enabled,v.Value value
 FROM dbo.StockAttributes a LEFT JOIN dbo.StoreStockAttributes s ON s.StoreId=@Store AND s.AttributeId=a.Id LEFT JOIN dbo.ProductStockValues v ON v.ProductId=@Product AND v.AttributeId=a.Id
 WHERE (@Operation IN ('admin-list','create','edit') OR (@Operation IN ('store-list','select') AND (a.Active=1 OR s.Enabled=1)) OR (@Operation IN ('values','write') AND ((s.Enabled=1 AND a.Active=1) OR v.Value IS NOT NULL))) ORDER BY a.Name FOR JSON PATH, INCLUDE_NULL_VALUES);
 COMMIT;
 SELECT @Result Json;
END;
