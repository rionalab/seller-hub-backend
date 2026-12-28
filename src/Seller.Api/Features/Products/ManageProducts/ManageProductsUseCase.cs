using Seller.Api.Common.Security;
using Seller.Api.Features.Products.Repositories;
using Seller.Api.Features.Stores;
using Seller.Api.Features.Stores.Repositories;

namespace Seller.Api.Features.Products.ManageProducts;

public sealed class ManageProductsUseCase(IProductRepository products, IStoreRepository stores, ICurrentUser user)
{
    private async Task<Guid> RequireAsync(Guid store, string permission, CancellationToken ct)
    {
        if (user.IsSuperadmin || user.AccountId is not { } actor) throw new ProductException(403);
        try
        {
            var access = await stores.AccessAsync(actor, store, ct);
            if (access.GetProperty("roleCode").GetString() != "owner" &&
                !access.GetProperty("permissionCodes").EnumerateArray().Any(p => p.GetString() == permission))
                throw new ProductException(403);
        }
        catch (StoreAccessException e) { throw new ProductException(e.Status); }
        return actor;
    }
    public async Task<ProductContracts.Pricing> Pricing(Guid store, Guid id, CancellationToken ct) =>
        await products.Pricing(await RequireAsync(store,"products.read",ct), store, id, ct);
    public async Task<ProductContracts.Pricing> SavePricing(Guid store, Guid id, ProductContracts.Pricing input, CancellationToken ct)
    {
        var actor = await RequireAsync(store,"products.manage",ct);
        if (input.Price.HasValue == (input.Variants.Length > 0) || input.Variants.Any(v => v is null || string.IsNullOrWhiteSpace(v.Name)))
            throw new ProductException(400);
        var variants = input.Variants.Select(v => v with { Name = v.Name.Trim() }).ToArray();
        return await products.SavePricing(actor, store, id, input with { Variants=variants }, user.TraceId, ct);
    }
    public async Task<ProductContracts.Category[]> Categories(Guid store,CancellationToken ct) =>
        await products.Categories(await RequireAsync(store,"products.read",ct),store,ct);
    public async Task<ProductContracts.Category> SaveCategory(Guid store,Guid? id,ProductContracts.CategoryWrite input,CancellationToken ct)
    {
        var actor = await RequireAsync(store,"products.manage",ct);
        if (id.HasValue != input.Version.HasValue || input.Version < 1) throw new ProductException(400);
        return await products.SaveCategory(actor,store,id,input,ct);
    }
    public async Task<ProductContracts.ProductPage> ListAsync(Guid store, int page, int pageSize, string? search, bool? active, CancellationToken ct) =>
        await products.ListAsync(await RequireAsync(store, "products.read", ct), store, page, pageSize, string.IsNullOrWhiteSpace(search) ? null : search.Trim(), active, ct);
    public async Task<ProductContracts.Product> GetAsync(Guid store, Guid id, CancellationToken ct) =>
        await products.GetAsync(await RequireAsync(store, "products.read", ct), store, id, ct);
    public async Task<ProductContracts.Product> SaveAsync(Guid store, Guid? id, ProductContracts.WriteRequest request, CancellationToken ct)
    {
        var actor = await RequireAsync(store, "products.manage", ct);
        if (string.IsNullOrWhiteSpace(request.Name) || request.IsActive is null ||
            (id is not null && request.Version is null) || (id is null && request.Version is not null))
            throw new ProductException(400);
        var normalized = request with { Name = request.Name.Trim(), Sku = string.IsNullOrEmpty(request.Sku) ? null : request.Sku.ToUpperInvariant(), Description = request.Description?.Trim() ?? "" };
        return await products.SaveAsync(actor, store, id, normalized, user.TraceId, ct);
    }
}
