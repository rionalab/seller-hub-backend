using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Seller.Api.Common.Responses;
using Seller.Api.Features.Login;
using Seller.Api.Features.Stores.ManageAccess;

namespace Seller.Api.Features.Stores;

[ApiController,Route("api/v1"),Authorize(AuthenticationSchemes=SessionHandler.SchemeName)]
public sealed class StoresController(ManageAccessUseCase useCase,IWebHostEnvironment environment,ILogger<StoresController> logger) : ControllerBase
{
    private async Task<IActionResult> Run(Func<Task<object>> action,int status=200)
    {
        try { return StatusCode(status,new ApiResponse<object>(true,"OK",await action(),[],HttpContext.TraceIdentifier)); }
        catch(StoreAccessException e)
        {
            logger.LogWarning("Store access rejected. Status {Status}, Actor {Actor}, Method {Method}, Path {Path}, Trace {TraceId}",
                e.Status, User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value, Request.Method, Request.Path.Value, HttpContext.TraceIdentifier);
            return StatusCode(e.Status,new ApiResponse<object>(false,e.Message,null,[],HttpContext.TraceIdentifier));
        }
    }
    [HttpGet("stores")]
    public Task<IActionResult> Stores(CancellationToken ct)=>Run(async()=>await useCase.ListAsync(ct));
    [HttpPost("stores")]
    public Task<IActionResult> Create(StoreContracts.CreateStore request,CancellationToken ct)=>Run(async()=>await useCase.CreateAsync(request.Name,ct),201);
    [HttpGet("stores/{storeId:guid}/access")]
    public Task<IActionResult> Access(Guid storeId,CancellationToken ct)=>Run(async()=>await useCase.AccessAsync(storeId,ct));
    [HttpGet("stores/{storeId:guid}/memberships")]
    public Task<IActionResult> Members(Guid storeId,[FromQuery,Range(1,1000000)] int page=1,CancellationToken ct=default)=>Run(async()=>await useCase.MembersAsync(storeId,page,ct));
    [HttpPatch("stores/{storeId:guid}/memberships/{id:guid}")]
    public Task<IActionResult> Change(Guid storeId,Guid id,StoreContracts.ChangeMember request,CancellationToken ct)=>Run(async()=>await useCase.ChangeAsync(storeId,id,request.Version,request.RoleCode,request.PermissionCodes,false,ct));
    [HttpDelete("stores/{storeId:guid}/memberships/{id:guid}")]
    public Task<IActionResult> Revoke(Guid storeId,Guid id,[FromQuery,Range(1,int.MaxValue)] int version,CancellationToken ct)=>Run(async()=>await useCase.ChangeAsync(storeId,id,version,null,null,true,ct));
    [HttpGet("stores/{storeId:guid}/invitations")]
    public Task<IActionResult> Invitations(Guid storeId,[FromQuery,Range(1,1000000)] int page=1,CancellationToken ct=default)=>Run(async()=>await useCase.InvitationsAsync(storeId,page,ct));
    [HttpPost("stores/{storeId:guid}/invitations"),EnableRateLimiting("invitations")]
    public Task<IActionResult> Invite(Guid storeId,StoreContracts.Invite request,CancellationToken ct)=>Run(()=>useCase.InviteAsync(storeId,null,null,request,ct),201);
    [HttpPost("stores/{storeId:guid}/invitations/{id:guid}/resends"),EnableRateLimiting("invitations")]
    public Task<IActionResult> Resend(Guid storeId,Guid id,[FromQuery,Range(1,int.MaxValue)] int version,CancellationToken ct)=>Run(()=>useCase.InviteAsync(storeId,id,version,null,ct));
    [HttpDelete("stores/{storeId:guid}/invitations/{id:guid}")]
    public Task<IActionResult> RevokeInvitation(Guid storeId,Guid id,[FromQuery,Range(1,int.MaxValue)] int version,CancellationToken ct)=>Run(async()=>await useCase.RevokeInvitationAsync(storeId,id,version,ct));
    [HttpPost("invitations/previews"),AllowAnonymous,EnableRateLimiting("invitations")]
    public Task<IActionResult> Preview(StoreContracts.InvitationToken request,CancellationToken ct)=>Run(async()=>await useCase.PreviewAsync(request.Token,ct));
    [HttpPost("invitations/acceptances"),AllowAnonymous,EnableRateLimiting("invitations")]
    public Task<IActionResult> Accept(StoreContracts.AcceptInvitation request,CancellationToken ct)=>Run(async()=>
    {
        if(Request.Headers["X-Seller-Request"]!="1") throw new StoreAccessException(400);
        if(Request.Headers.ContainsKey("Authorization")) throw new StoreAccessException(401);
        if(Request.Cookies.ContainsKey(SessionHandler.CookieName))
        {
            var result=await HttpContext.AuthenticateAsync(SessionHandler.SchemeName);
            if(!result.Succeeded) throw new StoreAccessException(401);
            HttpContext.User=result.Principal!;
        }
        var accepted=await useCase.AcceptAsync(request,ct);
        Response.Cookies.Append(SessionHandler.CookieName,accepted.Session,new CookieOptions
        {HttpOnly=true,Secure=!environment.IsDevelopment()||Request.IsHttps,SameSite=SameSiteMode.Strict,Path="/api"});
        return accepted.Data;
    });
}
