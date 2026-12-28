using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Api.Common.Responses;
using Seller.Api.Common.Security;
using Seller.Api.Features.Login;
using Seller.Api.Infrastructure.Persistence.Products;

namespace Seller.Api.Features.Products;

[ApiController, Authorize(AuthenticationSchemes=SessionHandler.SchemeName), Route("api/v1/stores/{store:guid}/products/{product:guid}/inventory")]
public sealed class InventoryController(ICurrentUser user, StockAttributeRepository repository) : ControllerBase
{
    public sealed record Line(Guid Id,decimal Amount);
    public sealed record Movement(Guid RequestId,[Range(0,int.MaxValue)] int Revision,[Required] string Action,
        [Required,MaxLength(300)] string Reason, decimal? Quantity,Guid? VariantId,[MaxLength(30)] string? Unit,int? Digits,[MaxLength(100)] Line[]? Lines);
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);
    private static bool Invalid(decimal n) => n<0 || n>999999999999.999999m || decimal.Round(n,6)!=n;
    [HttpGet] public Task<IActionResult> Get(Guid store,Guid product)=>Run(store,product,null);
    [HttpPost] public Task<IActionResult> Post(Guid store,Guid product, Movement input)=>Run(store,product,input);
    private async Task<IActionResult> Run(Guid store,Guid product,Movement? input)
    {
        if(user.AccountId is not Guid actor) return Unauthorized();
        try {
            if(input!=null && (input.RequestId==Guid.Empty || string.IsNullOrWhiteSpace(input.Reason) ||
                input.Action is not ("open" or "in" or "out" or "shared" or "separate") ||
                (input.Quantity.HasValue && Invalid(input.Quantity.Value)) || input.Lines?.Any(x=>x==null || Invalid(x.Amount))==true))
                throw new ProductException(400);
            var data=await repository.Inventory(new { Actor=actor,Store=store,Product=product,Payload=input==null?null:JsonSerializer.Serialize(input,Json) },HttpContext.RequestAborted);
            return Ok(new ApiResponse<JsonElement>(true,"OK",data,[],HttpContext.TraceIdentifier));
        } catch(ProductException e){return StatusCode(e.Status,new ApiResponse<object>(false,e.Message,null,[],HttpContext.TraceIdentifier));}
    }
}
