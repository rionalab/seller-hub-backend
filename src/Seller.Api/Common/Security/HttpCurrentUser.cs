using System.Security.Claims;

namespace Seller.Api.Common.Security;

public sealed class HttpCurrentUser(IHttpContextAccessor accessor) : ICurrentUser
{
    public Guid? AccountId => Guid.TryParse(accessor.HttpContext?.User.FindFirstValue(ClaimTypes.NameIdentifier), out var id)
        && id != Guid.Empty ? id : null;
    public bool IsSuperadmin => accessor.HttpContext?.User.HasClaim("isSuperadmin", "True") == true;
    public string TraceId => accessor.HttpContext?.TraceIdentifier ?? throw new InvalidOperationException("Request required.");
}
