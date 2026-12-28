using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.AspNetCore.Identity;
using Seller.Api.Common.Security;
using Seller.Api.Features.Login;
using Seller.Api.Features.Stores.Repositories;

namespace Seller.Api.Features.Stores.ManageAccess;

public sealed class ManageAccessUseCase(IStoreRepository repository,ICurrentUser user,IInvitationMail mail)
{
    private Guid Actor => !user.IsSuperadmin && user.AccountId is {} id ? id : throw new StoreAccessException(403);
    public Task<JsonElement> ListAsync(CancellationToken ct)=>repository.ListAsync(Actor,ct);
    public Task<JsonElement> CreateAsync(string name,CancellationToken ct)
    {
        if(string.IsNullOrWhiteSpace(name)) throw new StoreAccessException(400);
        return repository.CreateAsync(Actor,name.Trim(),user.TraceId,ct);
    }
    public Task<JsonElement> AccessAsync(Guid store,CancellationToken ct)=>repository.AccessAsync(Actor,store,ct);
    private async Task<JsonElement> OwnerAsync(Guid store,CancellationToken ct)
    {
        var access=await AccessAsync(store,ct);
        if(access.GetProperty("roleCode").GetString()!="owner") throw new StoreAccessException(403);
        return access;
    }
    private static string[] Permissions(JsonElement access,string role,string[]? requested)
    {
        if(role is not ("manager" or "staff")) throw new StoreAccessException(400);
        var catalog=access.GetProperty("catalog").EnumerateArray().ToArray();
        var result=requested??catalog.Where(x=>x.GetProperty(role+"Default").GetBoolean()).Select(x=>x.GetProperty("code").GetString()!).ToArray();
        if(result.Length>30 || result.Distinct().Count()!=result.Length || result.Any(x=>!catalog.Any(p=>p.GetProperty("code").GetString()==x))) throw new StoreAccessException(400);
        return result;
    }
    public async Task<JsonElement> MembersAsync(Guid store,int page,CancellationToken ct)
    { await OwnerAsync(store,ct); return await repository.MembersAsync(Actor,store,page,ct); }
    public async Task<JsonElement> ChangeAsync(Guid store,Guid id,int version,string? role,string[]? permissions,bool revoke,CancellationToken ct)
    {
        var access=await OwnerAsync(store,ct);
        if(!revoke) permissions=Permissions(access,role!,permissions??throw new StoreAccessException(400));
        return await repository.ChangeAsync(Actor,store,id,version,role,permissions,revoke,user.TraceId,ct);
    }
    public async Task<JsonElement> InvitationsAsync(Guid store,int page,CancellationToken ct)
    { await OwnerAsync(store,ct); return await repository.InvitationsAsync(Actor,store,page,ct); }
    public async Task<object> InviteAsync(Guid store,Guid? id,int? version,StoreContracts.Invite? request,CancellationToken ct)
    {
        var access=await OwnerAsync(store,ct);
        var permissions=request is null ? null : Permissions(access,request.RoleCode,request.PermissionCodes);
        mail.ValidateConfiguration();
        var secret=Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        var invitation=await repository.InviteAsync(Actor,store,id,version,request?.Email.Trim().ToLowerInvariant(),request?.RoleCode,permissions,LoginController.Digest(secret),user.TraceId,ct);
        var sent=await mail.SendAsync(invitation.GetProperty("email").GetString()!,secret,ct);
        return new {invitation,deliveryStatus=sent?"sent":"failed"};
    }
    public async Task<JsonElement> RevokeInvitationAsync(Guid store,Guid id,int version,CancellationToken ct)
    { await OwnerAsync(store,ct); return await repository.RevokeInvitationAsync(Actor,store,id,version,user.TraceId,ct); }
    public Task<JsonElement> PreviewAsync(string token,CancellationToken ct)=>repository.PreviewAsync(LoginController.Digest(token.ToUpperInvariant()),ct);
    public async Task<(JsonElement Data,string Session)> AcceptAsync(StoreContracts.AcceptInvitation request,CancellationToken ct)
    {
        if(user.IsSuperadmin) throw new StoreAccessException(403);
        string? passwordHash=null;
        if(user.AccountId is null)
        {
            var preview=await PreviewAsync(request.Token,ct);
            if(preview.GetProperty("existingAccount").GetBoolean()) throw new StoreAccessException(401);
            if(string.IsNullOrWhiteSpace(request.Name) || request.Password is null || request.Password.Length is <12 or >128) throw new StoreAccessException(400);
            passwordHash=new PasswordHasher<object>().HashPassword(new object(),request.Password);
        }
        var session=Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        var data=await repository.AcceptAsync(user.AccountId,LoginController.Digest(request.Token.ToUpperInvariant()),request.Name?.Trim(),passwordHash,LoginController.Digest(session),user.TraceId,ct);
        return (data,session);
    }
}
