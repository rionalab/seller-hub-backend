using System.ComponentModel.DataAnnotations;

namespace Seller.Api.Features.Products;

public static class ProductContracts
{
    public sealed record WriteRequest(
        [Required, MaxLength(160)] string Name,
        [MaxLength(64), RegularExpression(@"^[A-Za-z0-9._-]*$")] string? Sku,
        [MaxLength(2000)] string? Description,
        [Required] bool? IsActive,
        [Range(1, int.MaxValue)] int? Version, Guid? CategoryId = null, bool SetCategory = false);
    public sealed record Category(Guid Id,string Name,bool IsActive,int Version);
    public sealed record CategoryWrite([Required,MaxLength(160)] string Name,[Required] bool? IsActive,int? Version);

    public sealed record Product(Guid Id, Guid StoreId, string Name, string? Sku, string Description,
        bool IsActive, int Version, DateTime CreatedUtc, DateTime UpdatedUtc, Guid? CategoryId = null, int? MinPrice = null, int? MaxPrice = null);
    public sealed record Variant([Required, MaxLength(100)] string Name, [Range(1,int.MaxValue)] int Price, [Required] bool? IsActive, Guid? Id = null);
    public sealed record Pricing([Range(1,int.MaxValue)] int Version, [Range(1,int.MaxValue)] int? Price, [Required,MaxLength(100)] Variant[] Variants);
    public sealed record ProductPage(Product[] Items, int Page, int PageSize, int TotalCount);
}
