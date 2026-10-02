namespace Seller.Commerce.Api.Shared.Configuration;

public sealed class AuthenticationOptions
{
    public string Authority { get; init; } = "";
    public string Audience { get; init; } = "";
}
public sealed class DatabaseOptions
{
    public string Backend { get; init; } = "";
}
