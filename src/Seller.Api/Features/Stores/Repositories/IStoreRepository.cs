using System.Text.Json;

namespace Seller.Api.Features.Stores.Repositories;

public interface IStoreRepository
{
    Task<JsonElement> ListAsync(Guid actor, CancellationToken ct);
    Task<JsonElement> CreateAsync(Guid actor,string name,string trace,CancellationToken ct);
    Task<JsonElement> AccessAsync(Guid actor,Guid store,CancellationToken ct);
    Task<JsonElement> MembersAsync(Guid actor,Guid store,int page,CancellationToken ct);
    Task<JsonElement> ChangeAsync(Guid actor,Guid store,Guid id,int version,string? role,string[]? permissions,bool revoke,string trace,CancellationToken ct);
    Task<JsonElement> InvitationsAsync(Guid actor,Guid store,int page,CancellationToken ct);
    Task<JsonElement> InviteAsync(Guid actor,Guid store,Guid? id,int? version,string? email,string? role,string[]? permissions,byte[] hash,string trace,CancellationToken ct);
    Task<JsonElement> RevokeInvitationAsync(Guid actor,Guid store,Guid id,int version,string trace,CancellationToken ct);
    Task<JsonElement> PreviewAsync(byte[] hash,CancellationToken ct);
    Task<JsonElement> AcceptAsync(Guid? actor,byte[] hash,string? name,string? passwordHash,byte[] sessionHash,string trace,CancellationToken ct);
}
