namespace Seller.Api.Modules.Identity.Features.Login;

public sealed class Request
{
    public string? Username { get; init; }
    public string? Password { get; init; }
}
