using System.Security.Claims;
using System.Text.Encodings.Web;
using Microsoft.AspNetCore.Authentication;
using Microsoft.Extensions.Options;

namespace Seller.Api.Features.Login;

public sealed class SessionHandler(IOptionsMonitor<AuthenticationSchemeOptions> options,
    ILoggerFactory logger, UrlEncoder encoder, ISessionReader sessions)
    : AuthenticationHandler<AuthenticationSchemeOptions>(options, logger, encoder)
{
    public const string SchemeName = "SellerSession";
    public const string CookieName = "seller.session";

    protected override async Task<AuthenticateResult> HandleAuthenticateAsync()
    {
        if (Request.Headers.ContainsKey("Authorization") ||
            !Request.Cookies.TryGetValue(CookieName, out var secret))
            return AuthenticateResult.NoResult();
        if (secret.Length != 64 || !secret.All(Uri.IsHexDigit))
            return AuthenticateResult.Fail("Invalid session.");
        if (!HttpMethods.IsGet(Request.Method) && !HttpMethods.IsHead(Request.Method) &&
            Request.Headers["X-Seller-Request"] != "1")
            return AuthenticateResult.Fail("Missing request header.");

        var user = await sessions.ReadAsync(LoginController.Digest(secret), Context.RequestAborted);
        if (user == null)
            return AuthenticateResult.Fail("Invalid session.");

        var identity = new ClaimsIdentity([
            new Claim(ClaimTypes.NameIdentifier, user.AccountId.ToString()),
            new Claim(ClaimTypes.Email, user.Email),
            new Claim("isSuperadmin", user.IsSuperadmin.ToString())
        ], SchemeName, ClaimTypes.Email, ClaimTypes.Role);
        return AuthenticateResult.Success(new AuthenticationTicket(new ClaimsPrincipal(identity), SchemeName));
    }
}
