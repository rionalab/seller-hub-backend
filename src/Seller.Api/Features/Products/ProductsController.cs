using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Api.Common.Responses;
using Seller.Api.Features.Login;
using Seller.Api.Features.Products.ManageProducts;

namespace Seller.Api.Features.Products;

[ApiController, Route("api/v1/stores/{storeId:guid}/products"), Authorize(AuthenticationSchemes = SessionHandler.SchemeName)]
public sealed class ProductsController(ManageProductsUseCase useCase, ILogger<ProductsController> logger) : ControllerBase
{
    private async Task<IActionResult> Run<T>(Func<Task<T>> action, bool created = false)
    {
        try
        {
            var data = await action();
            if (created && data is ProductContracts.Product product)
                Response.Headers.Location = $"/api/v1/stores/{product.StoreId}/products/{product.Id}";
            return StatusCode(created ? 201 : 200, new ApiResponse<T>(true, "OK", data, [], HttpContext.TraceIdentifier));
        }
        catch (ProductException e)
        {
            logger.LogWarning("Product request rejected. Status {Status} Path {Path} Trace {TraceId}", e.Status, Request.Path.Value, HttpContext.TraceIdentifier);
            return StatusCode(e.Status, new ApiResponse<object>(false, e.Message, null, [], HttpContext.TraceIdentifier));
        }
    }
    [HttpGet("{id:guid}/prices"), ProducesResponseType<ApiResponse<ProductContracts.Pricing>>(200)]
    public Task<IActionResult> Prices(Guid storeId, Guid id, CancellationToken ct) => Run(() => useCase.Pricing(storeId,id,ct));
    [HttpPut("{id:guid}/prices"), ProducesResponseType<ApiResponse<ProductContracts.Pricing>>(200)]
    public Task<IActionResult> SavePrices(Guid storeId, Guid id, ProductContracts.Pricing input, CancellationToken ct) => Run(() => useCase.SavePricing(storeId,id,input,ct));
    [HttpGet("~/api/v1/stores/{storeId:guid}/categories"), ProducesResponseType<ApiResponse<ProductContracts.Category[]>>(200)]
    public Task<IActionResult> Categories(Guid storeId,CancellationToken ct) => Run(() => useCase.Categories(storeId,ct));
    [HttpPost("~/api/v1/stores/{storeId:guid}/categories"), ProducesResponseType<ApiResponse<ProductContracts.Category>>(201)]
    public Task<IActionResult> CreateCategory(Guid storeId,ProductContracts.CategoryWrite input,CancellationToken ct) => Run(() => useCase.SaveCategory(storeId,null,input,ct),true);
    [HttpPut("~/api/v1/stores/{storeId:guid}/categories/{id:guid}"), ProducesResponseType<ApiResponse<ProductContracts.Category>>(200)]
    public Task<IActionResult> UpdateCategory(Guid storeId,Guid id,ProductContracts.CategoryWrite input,CancellationToken ct) => Run(() => useCase.SaveCategory(storeId,id,input,ct));
    [HttpGet, ProducesResponseType<ApiResponse<ProductContracts.ProductPage>>(200)]
    public Task<IActionResult> List(Guid storeId, [FromQuery, Range(1, 1000000)] int page = 1,
        [FromQuery, Range(1, 100)] int pageSize = 20, [FromQuery, MaxLength(160)] string? search = null,
        [FromQuery] bool? active = null, CancellationToken ct = default) => Run(() => useCase.ListAsync(storeId, page, pageSize, search, active, ct));
    [HttpGet("{id:guid}"), ProducesResponseType<ApiResponse<ProductContracts.Product>>(200)]
    public Task<IActionResult> Get(Guid storeId, Guid id, CancellationToken ct) => Run(() => useCase.GetAsync(storeId, id, ct));
    [HttpPost, ProducesResponseType<ApiResponse<ProductContracts.Product>>(201)]
    public Task<IActionResult> Create(Guid storeId, ProductContracts.WriteRequest request, CancellationToken ct) => Run(() => useCase.SaveAsync(storeId, null, request, ct), true);
    [HttpPut("{id:guid}"), ProducesResponseType<ApiResponse<ProductContracts.Product>>(200)]
    public Task<IActionResult> Update(Guid storeId, Guid id, ProductContracts.WriteRequest request, CancellationToken ct) => Run(() => useCase.SaveAsync(storeId, id, request, ct));
}
