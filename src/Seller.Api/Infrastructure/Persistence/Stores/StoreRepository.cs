using System.Data;
using System.Text.Json;
using Dapper;
using Microsoft.Data.SqlClient;
using Seller.Api.Features.Stores;
using Seller.Api.Features.Stores.Repositories;

namespace Seller.Api.Infrastructure.Persistence.Stores;

public sealed class StoreRepository(SqlConnectionFactory connections) : IStoreRepository
{
    private async Task<JsonElement> ReadAsync(string procedure,object args,CancellationToken ct)
    {
        using var db=connections.Create();
        try
        {
            var json=await db.QuerySingleAsync<string>(new CommandDefinition("dbo."+procedure,args,commandType:CommandType.StoredProcedure,cancellationToken:ct));
            return JsonSerializer.Deserialize<JsonElement>(json);
        }
        catch(SqlException e) when(e.Number is >=50400 and <=50410) { throw new StoreAccessException(e.Number-50000); }
        catch(SqlException e) when(e.Number is 2601 or 2627 or 1205) { throw new StoreAccessException(409); }
    }
    public Task<JsonElement> ListAsync(Guid actor,CancellationToken ct)=>ReadAsync("Stores_List",new {ActorAccountId=actor},ct);
    public Task<JsonElement> CreateAsync(Guid actor,string name,string trace,CancellationToken ct)=>ReadAsync("Stores_Create",new {ActorAccountId=actor,Name=name,TraceId=trace},ct);
    public Task<JsonElement> AccessAsync(Guid actor,Guid store,CancellationToken ct)=>ReadAsync("StoreMemberships_Access",new {ActorAccountId=actor,StoreId=store},ct);
    public Task<JsonElement> MembersAsync(Guid actor,Guid store,int page,CancellationToken ct)=>ReadAsync("StoreMemberships_List",new {ActorAccountId=actor,StoreId=store,Page=page},ct);
    public Task<JsonElement> ChangeAsync(Guid actor,Guid store,Guid id,int version,string? role,string[]? permissions,bool revoke,string trace,CancellationToken ct)=>ReadAsync("StoreMemberships_Change",
        new {ActorAccountId=actor,StoreId=store,Id=id,Version=version,RoleCode=role,PermissionCodes=permissions is null ? null : JsonSerializer.Serialize(permissions),Revoke=revoke,TraceId=trace},ct);
    public Task<JsonElement> InvitationsAsync(Guid actor,Guid store,int page,CancellationToken ct)=>ReadAsync("StoreInvitations_List",new {ActorAccountId=actor,StoreId=store,Page=page},ct);
    public Task<JsonElement> InviteAsync(Guid actor,Guid store,Guid? id,int? version,string? email,string? role,string[]? permissions,byte[] hash,string trace,CancellationToken ct)=>ReadAsync("StoreInvitations_Save",
        new {ActorAccountId=actor,StoreId=store,Id=id,Version=version,Email=email,RoleCode=role,PermissionCodes=permissions is null ? null : JsonSerializer.Serialize(permissions),TokenHash=hash,TraceId=trace},ct);
    public Task<JsonElement> RevokeInvitationAsync(Guid actor,Guid store,Guid id,int version,string trace,CancellationToken ct)=>ReadAsync("StoreInvitations_Revoke",new {ActorAccountId=actor,StoreId=store,Id=id,Version=version,TraceId=trace},ct);
    public Task<JsonElement> PreviewAsync(byte[] hash,CancellationToken ct)=>ReadAsync("StoreInvitations_Preview",new {TokenHash=hash},ct);
    public Task<JsonElement> AcceptAsync(Guid? actor,byte[] hash,string? name,string? passwordHash,byte[] sessionHash,string trace,CancellationToken ct)=>ReadAsync("StoreInvitations_Accept",
        new {ActorAccountId=actor,TokenHash=hash,Name=name,PasswordHash=passwordHash,SessionTokenHash=sessionHash,TraceId=trace},ct);
}
