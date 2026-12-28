using System.ComponentModel.DataAnnotations;

namespace Seller.Api.Features.Stores;

// HTTP contracts are grouped here for the small membership feature.
public static class StoreContracts
{
    public sealed record CreateStore([Required,MaxLength(120)] string Name);
    public sealed record ChangeMember([Required,RegularExpression("^(staff|manager)$")] string RoleCode,
        [Required,MaxLength(30)] string[] PermissionCodes,[Range(1,int.MaxValue)] int Version);
    public sealed record Invite([Required,EmailAddress,MaxLength(254)] string Email,
        [Required,RegularExpression("^(staff|manager)$")] string RoleCode,[MaxLength(30)] string[]? PermissionCodes);
    public sealed record InvitationToken([Required,RegularExpression("^[A-Fa-f0-9]{64}$")] string Token);
    public sealed record AcceptInvitation([Required,RegularExpression("^[A-Fa-f0-9]{64}$")] string Token,
        [MaxLength(120)] string? Name,[MinLength(12),MaxLength(128)] string? Password);
}
