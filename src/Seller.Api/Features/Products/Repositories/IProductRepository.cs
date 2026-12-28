namespace Seller.Api.Features.Products.Repositories;

public interface IProductRepository
{
    Task<ProductContracts.Pricing> Pricing(Guid actor, Guid store, Guid id, CancellationToken ct);
    Task<ProductContracts.Pricing> SavePricing(Guid actor, Guid store, Guid id, ProductContracts.Pricing input, string trace, CancellationToken ct);
    Task<ProductContracts.Category[]> Categories(Guid actor, Guid store, CancellationToken ct);
    Task<ProductContracts.Category> SaveCategory(Guid actor, Guid store, Guid? id, ProductContracts.CategoryWrite input, CancellationToken ct);
    Task<ProductContracts.ProductPage> ListAsync(Guid actor, Guid store, int page, int pageSize, string? search, bool? active, CancellationToken ct);
    Task<ProductContracts.Product> GetAsync(Guid actor, Guid store, Guid id, CancellationToken ct);
    Task<ProductContracts.Product> SaveAsync(Guid actor, Guid store, Guid? id, ProductContracts.WriteRequest request, string trace, CancellationToken ct);
}
