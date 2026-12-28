CREATE TABLE dbo.Inventory (
 ProductId uniqueidentifier PRIMARY KEY REFERENCES dbo.Products(Id), Unit nvarchar(30) NOT NULL,
 Digits int NOT NULL, Mode varchar(10) NOT NULL, Balance decimal(18,6) NOT NULL CHECK(Balance>=0), Revision int NOT NULL);
CREATE TABLE dbo.InventoryVariants (
 ProductId uniqueidentifier REFERENCES dbo.Inventory(ProductId), VariantId uniqueidentifier NOT NULL,
 Balance decimal(18,6) NOT NULL CHECK(Balance>=0), Factor decimal(18,6) NOT NULL CHECK(Factor>0), PRIMARY KEY(ProductId,VariantId));
CREATE TABLE dbo.InventoryEvents (
 Seq bigint IDENTITY PRIMARY KEY, ProductId uniqueidentifier REFERENCES dbo.Inventory(ProductId),
 RequestId uniqueidentifier NOT NULL, Actor uniqueidentifier NOT NULL, Payload nvarchar(max) NOT NULL,
 BaseChange decimal(18,6) NOT NULL, CreatedUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(), UNIQUE(ProductId,RequestId));
UPDATE p SET Variants=(SELECT NEWID() id,v.name,v.price,v.isActive FROM OPENJSON(p.Variants)
 WITH(name nvarchar(100),price int,isActive bit) v FOR JSON PATH)
FROM dbo.Products p WHERE p.Variants<>'[]';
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
 DECLARE @Current nvarchar(max)=(SELECT Variants FROM dbo.Products WHERE Id=@Id);
 DECLARE @Ids TABLE(pos int,id uniqueidentifier,name nvarchar(100),price int,isActive bit);
 INSERT @Ids SELECT CONVERT(int,j.[key]),COALESCE(v.id,old.id,NEWID()),v.name,v.price,v.isActive
 FROM OPENJSON(@Variants) j CROSS APPLY OPENJSON(j.value) WITH(id uniqueidentifier,name nvarchar(100),price int,isActive bit) v
 LEFT JOIN OPENJSON(@Current) WITH(id uniqueidentifier,name nvarchar(100)) old ON v.id IS NULL AND old.name=v.name;
 IF EXISTS(SELECT id FROM @Ids GROUP BY id HAVING COUNT(*)>1) THROW 50400,'Duplicate variant ID.',1;
 IF EXISTS(SELECT id FROM OPENJSON(@Variants) WITH(id uniqueidentifier) WHERE id IS NOT NULL EXCEPT SELECT id FROM OPENJSON(@Current) WITH(id uniqueidentifier)) THROW 50400,'Unknown variant ID.',1;
 IF EXISTS(SELECT VariantId FROM dbo.InventoryVariants WHERE ProductId=@Id EXCEPT SELECT id FROM @Ids) THROW 50409,'Tracked variant must be retained.',1;
 SET @Variants=COALESCE((SELECT id,name,price,isActive FROM @Ids ORDER BY pos FOR JSON PATH),'[]');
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

CREATE OR ALTER PROCEDURE dbo.Inventory_Execute @Actor uniqueidentifier,@Store uniqueidentifier,@Product uniqueidentifier,@Payload nvarchar(max)=NULL AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @Lock uniqueidentifier,@Variants nvarchar(max);
 SELECT @Lock=Id FROM dbo.Stores WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Store;
 EXEC dbo.StorePermissions_Require @Actor,@Store,'inventory.manage';
 SELECT @Variants=Variants FROM dbo.Products WHERE Id=@Product AND StoreId=@Store;
 IF @Variants IS NULL THROW 50404,'Unknown product.',1;
 DECLARE @Key uniqueidentifier=JSON_VALUE(@Payload,'$.requestId'),@Action varchar(12)=JSON_VALUE(@Payload,'$.action'),
 @Expected int=JSON_VALUE(@Payload,'$.revision'),@Variant uniqueidentifier=JSON_VALUE(@Payload,'$.variantId'),
 @Qty decimal(18,6)=JSON_VALUE(@Payload,'$.quantity'),@Change decimal(38,12)=0,
 @Balance decimal(18,6),@Digits int,@Mode varchar(10),@Revision int;
 SELECT @Mode=Mode,@Balance=Balance,@Digits=Digits,@Revision=Revision FROM dbo.Inventory WHERE ProductId=@Product;
 IF @Payload IS NOT NULL AND EXISTS(SELECT 1 FROM dbo.InventoryEvents WHERE ProductId=@Product AND RequestId=@Key AND (Actor<>@Actor OR Payload COLLATE Latin1_General_100_BIN2<>@Payload)) THROW 50409,'Reused request.',1;
 IF @Payload IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.InventoryEvents WHERE ProductId=@Product AND RequestId=@Key)
 BEGIN
  IF @Expected<>ISNULL(@Revision,0) THROW 50409,'Stale stock.',1;
  IF @Action='open'
  BEGIN
   IF @Revision IS NOT NULL THROW 50409,'Already opened.',1;
   SET @Digits=JSON_VALUE(@Payload,'$.digits');
   IF @Qty IS NULL OR @Qty<0 OR ROUND(@Qty,@Digits)<>@Qty OR @Digits IS NULL OR @Digits NOT BETWEEN 0 AND 6 OR NULLIF(TRIM(JSON_VALUE(@Payload,'$.unit')),'') IS NULL THROW 50400,'Invalid opening.',1;
   INSERT dbo.Inventory VALUES(@Product,JSON_VALUE(@Payload,'$.unit'),@Digits,'simple',@Qty,0);
   SET @Change=@Qty;
  END
  ELSE IF @Action IN ('separate','shared')
  BEGIN
   IF @Revision IS NULL OR (@Mode<>'simple' AND @Mode<>@Action) THROW 50409,'Invalid transition.',1;
   DECLARE @Lines TABLE(Id uniqueidentifier,Amount decimal(18,6));
   INSERT @Lines SELECT id,amount FROM OPENJSON(@Payload,'$.lines') WITH(id uniqueidentifier,amount decimal(18,6));
   IF NOT EXISTS(SELECT 1 FROM @Lines) OR EXISTS(SELECT Id FROM @Lines GROUP BY Id HAVING COUNT(*)>1)
    OR EXISTS(SELECT Id FROM @Lines EXCEPT SELECT id FROM OPENJSON(@Variants) WITH(id uniqueidentifier))
    OR EXISTS(SELECT id FROM OPENJSON(@Variants) WITH(id uniqueidentifier) EXCEPT SELECT Id FROM @Lines)
    OR EXISTS(SELECT 1 FROM @Lines WHERE Amount IS NULL OR Amount<0 OR ROUND(Amount,@Digits)<>Amount OR (@Action='shared' AND Amount=0)) THROW 50400,'Invalid allocation.',1;
   IF @Action='separate' AND ((SELECT SUM(Amount) FROM @Lines)<>@Balance OR (@Mode='separate' AND EXISTS(SELECT VariantId,Balance FROM dbo.InventoryVariants WHERE ProductId=@Product EXCEPT SELECT Id,Amount FROM @Lines))) THROW 50400,'Allocation mismatch.',1;
   DELETE dbo.InventoryVariants WHERE ProductId=@Product;
   INSERT dbo.InventoryVariants SELECT @Product,Id,CASE WHEN @Action='separate' THEN Amount ELSE 0 END,CASE WHEN @Action='shared' THEN Amount ELSE 1 END FROM @Lines;
   UPDATE dbo.Inventory SET Mode=@Action WHERE ProductId=@Product;
  END
  ELSE IF @Action IN ('in','out')
  BEGIN
   IF @Revision IS NULL OR @Qty IS NULL OR @Qty<=0 THROW 50400,'Invalid quantity.',1;
   IF EXISTS(SELECT id FROM OPENJSON(@Variants) WITH(id uniqueidentifier) EXCEPT SELECT VariantId FROM dbo.InventoryVariants WHERE ProductId=@Product) THROW 50409,'Configure variants first.',1;
   DECLARE @Factor decimal(18,6)=1;
   IF @Mode='simple' AND @Variant IS NOT NULL THROW 50400,'Unexpected variant.',1;
   IF @Mode<>'simple'
   BEGIN
    SELECT @Factor=Factor FROM dbo.InventoryVariants WHERE ProductId=@Product AND VariantId=@Variant;
    IF @@ROWCOUNT=0 THROW 50400,'Unknown variant.',1;
   END
   SET @Change=@Qty*@Factor;
   IF @Action='out' SET @Change=-@Change;
   IF ABS(@Change)>999999999999.999999 OR ROUND(@Change,@Digits)<>@Change OR @Balance+@Change NOT BETWEEN 0 AND 999999999999.999999 THROW 50400,'Invalid balance.',1;
   IF @Mode='separate'
   BEGIN
    UPDATE dbo.InventoryVariants SET Balance=Balance+@Change WHERE ProductId=@Product AND VariantId=@Variant AND Balance+@Change>=0;
    IF @@ROWCOUNT=0 THROW 50400,'Insufficient variant stock.',1;
   END
   UPDATE dbo.Inventory SET Balance=Balance+@Change WHERE ProductId=@Product;
  END
  ELSE THROW 50400,'Unknown action.',1;
  UPDATE dbo.Inventory SET Revision=Revision+1 WHERE ProductId=@Product;
  INSERT dbo.InventoryEvents(ProductId,RequestId,Actor,Payload,BaseChange) VALUES(@Product,@Key,@Actor,@Payload,@Change);
 END;
 SELECT (SELECT ISNULL(i.Revision,0) revision,i.Unit unit,i.Digits digits,i.Mode mode,i.Balance balance,
 JSON_QUERY(COALESCE((SELECT v.id,v.name,b.Balance balance,b.Factor factor FROM OPENJSON(@Variants) WITH(id uniqueidentifier,name nvarchar(100)) v LEFT JOIN dbo.InventoryVariants b ON b.ProductId=@Product AND b.VariantId=v.id FOR JSON PATH,INCLUDE_NULL_VALUES),'[]')) variants,
 JSON_QUERY(COALESCE((SELECT TOP(100) Seq seq,Actor actor,CreatedUtc createdUtc,BaseChange baseChange,JSON_QUERY(Payload) command FROM dbo.InventoryEvents WHERE ProductId=@Product ORDER BY Seq DESC FOR JSON PATH),'[]')) history
 FROM (SELECT @Product id) p LEFT JOIN dbo.Inventory i ON i.ProductId=p.id FOR JSON PATH,INCLUDE_NULL_VALUES,WITHOUT_ARRAY_WRAPPER) Json;
 COMMIT;
END;
