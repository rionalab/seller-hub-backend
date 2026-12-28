namespace Seller.Api.Common.Security;

public interface ICurrentUser
{
    Guid? AccountId { get; }
    bool IsSuperadmin { get; }
    string TraceId { get; }
}
