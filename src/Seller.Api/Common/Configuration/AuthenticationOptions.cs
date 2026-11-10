namespace Seller.Api.Common.Configuration;

public sealed class AuthenticationOptions
{
    public string Authority { get; init; } = "";
    public string Audience { get; init; } = "";
}
