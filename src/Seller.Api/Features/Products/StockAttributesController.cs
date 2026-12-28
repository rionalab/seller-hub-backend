using System.ComponentModel.DataAnnotations;
using System.Data;
using System.Text.Json;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Seller.Api.Common.Security;
using Seller.Api.Common.Responses;
using Seller.Api.Features.Login;
using Seller.Api.Infrastructure.Persistence.Products;

namespace Seller.Api.Features.Products;

[ApiController, Authorize(AuthenticationSchemes=SessionHandler.SchemeName), Route("api/v1")]
public sealed class StockAttributesController(ICurrentUser user, StockAttributeRepository repository) : ControllerBase
{
    public sealed record Definition([Required,MaxLength(100)] string Name,[Required,RegularExpression("^(text|number|date|boolean|choice)$")] string Kind,[Required,MaxLength(100)] string[] Choices,[Required] bool? Active,int? Version);
    public sealed record Selection([Required] bool? Enabled);
    public sealed record StockValue([MaxLength(500)] string? Value);
    private async Task<IActionResult> Execute(string operation, Guid? store=null, Guid? product=null, Guid? id=null, Definition? input=null, bool? flag=null,string? value=null)
    {
        if(user.AccountId is not Guid actor) return Unauthorized();
        if(input!=null && (input.Choices.Any(x=>string.IsNullOrWhiteSpace(x)||x.Length>100) || input.Choices.Distinct(StringComparer.OrdinalIgnoreCase).Count()!=input.Choices.Length)) return BadRequest();
        try {
            var data=await repository.Execute(new {Actor=actor,Operation=operation,Store=store,Product=product,Id=id,Name=input?.Name,Kind=input?.Kind,Choices=input==null?null:JsonSerializer.Serialize(input.Choices),Flag=flag??input?.Active,Version=input?.Version,Value=value},HttpContext.RequestAborted);
            return Ok(new ApiResponse<JsonElement>(true,"OK",data,[],HttpContext.TraceIdentifier));
        } catch(ProductException e){return StatusCode(e.Status,new ApiResponse<object>(false,e.Message,null,[],HttpContext.TraceIdentifier));}
    }
    [HttpGet("stock-attributes")] public Task<IActionResult> Definitions()=>Execute("admin-list");
    [HttpPost("stock-attributes")] public Task<IActionResult> Create(Definition input)=>Execute("create",input:input);
    [HttpPut("stock-attributes/{id:guid}")] public Task<IActionResult> Edit(Guid id,Definition input)=>Execute("edit",id:id,input:input);
    [HttpGet("stores/{store:guid}/stock-attributes")] public Task<IActionResult> Available(Guid store)=>Execute("store-list",store);
    [HttpPut("stores/{store:guid}/stock-attributes/{id:guid}")] public Task<IActionResult> SelectAttribute(Guid store,Guid id,Selection input)=>Execute("select",store,id:id,flag:input.Enabled);
    [HttpGet("stores/{store:guid}/inventory/products")] public Task<IActionResult> Products(Guid store)=>Execute("products",store);
    [HttpGet("stores/{store:guid}/products/{product:guid}/stock-attributes")] public Task<IActionResult> Values(Guid store,Guid product)=>Execute("values",store,product);
    [HttpPut("stores/{store:guid}/products/{product:guid}/stock-attributes/{id:guid}")] public Task<IActionResult> Save(Guid store,Guid product,Guid id,StockValue input)=>Execute("write",store,product,id,value:input.Value);
}
