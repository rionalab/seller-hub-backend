using System.Data;
using System.Text.Json;
using Dapper;
using Microsoft.Data.SqlClient;
using Seller.Api.Features.Products;
using Seller.Api.Features.Products.Repositories;

namespace Seller.Api.Infrastructure.Persistence.Products;

public sealed class ProductRepository(SqlConnectionFactory connections) : IProductRepository
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    private async Task<T> ReadAsync<T>(string procedure, object args, CancellationToken ct)
    {
        using var db = connections.Create();
        try
        {
            var json = await db.QuerySingleAsync<string>(new CommandDefinition(procedure, args,
                commandType: CommandType.StoredProcedure, cancellationToken: ct));
            return JsonSerializer.Deserialize<T>(json, JsonOptions) ?? throw new InvalidOperationException("Missing product result.");
        }
        catch (SqlException e) when (e.Number is 50400 or 50403 or 50404 or 50409) { throw new ProductException(e.Number - 50000); }
        catch (SqlException e) when (e.Number is 2601 or 2627 or 1205) { throw new ProductException(409); }
    }
    public Task<ProductContracts.Pricing> Pricing(Guid actor, Guid store, Guid id, CancellationToken ct) =>
        ReadAsync<ProductContracts.Pricing>("dbo.ProductPrices_Get", new { ActorAccountId=actor, StoreId=store, Id=id }, ct);
    public Task<ProductContracts.Pricing> SavePricing(Guid actor, Guid store, Guid id, ProductContracts.Pricing input, string trace, CancellationToken ct) =>
        ReadAsync<ProductContracts.Pricing>("dbo.ProductPrices_Save", new { ActorAccountId=actor, StoreId=store, Id=id, input.Version, input.Price, Variants=JsonSerializer.Serialize(input.Variants,JsonOptions), TraceId=trace }, ct);
    public Task<ProductContracts.Category[]> Categories(Guid actor, Guid store, CancellationToken ct) =>
        ReadAsync<ProductContracts.Category[]>("dbo.ProductCategories_List",new {ActorAccountId=actor,StoreId=store},ct);
    public Task<ProductContracts.Category> SaveCategory(Guid actor, Guid store, Guid? id, ProductContracts.CategoryWrite input, CancellationToken ct) =>
        ReadAsync<ProductContracts.Category>("dbo.ProductCategories_Save",new {ActorAccountId=actor,StoreId=store,Id=id,input.Name,input.IsActive,input.Version},ct);
    public Task<ProductContracts.ProductPage> ListAsync(Guid actor, Guid store, int page, int pageSize, string? search, bool? active, CancellationToken ct) =>
        ReadAsync<ProductContracts.ProductPage>("dbo.Products_List", new { ActorAccountId = actor, StoreId = store, Page = page, PageSize = pageSize, Search = search, Active = active }, ct);
    public Task<ProductContracts.Product> GetAsync(Guid actor, Guid store, Guid id, CancellationToken ct) =>
        ReadAsync<ProductContracts.Product>("dbo.Products_Get", new { ActorAccountId = actor, StoreId = store, Id = id }, ct);
    public Task<ProductContracts.Product> SaveAsync(Guid actor, Guid store, Guid? id, ProductContracts.WriteRequest request, string trace, CancellationToken ct) =>
        ReadAsync<ProductContracts.Product>("dbo.Products_Save", new { ActorAccountId = actor, StoreId = store, Id = id, request.Version, request.Name, request.Sku, request.CategoryId, SetCategory = request.SetCategory || request.CategoryId.HasValue, request.Description, request.IsActive, TraceId = trace }, ct);
}
