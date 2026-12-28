using System.ComponentModel.DataAnnotations;
using System.Data;
using System.Security.Cryptography;
using System.Text;
using Dapper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Seller.Api.Common.Responses;
using Seller.Api.Infrastructure.Persistence;

namespace Seller.Api.Features.Login;

[ApiController, Route("api/auth")]
public sealed class LoginController(SqlConnectionFactory connections, IWebHostEnvironment environment) : ControllerBase
{
    private const string CookieName = SessionHandler.CookieName;
    private static readonly PasswordHasher<object> Hasher = new();
    private static readonly object HashContext = new();
    private static readonly string DummyHash = Hasher.HashPassword(HashContext, Convert.ToHexString(RandomNumberGenerator.GetBytes(32)));

    public sealed record LoginRequest([Required, EmailAddress, MaxLength(254)] string Email,
        [Required, MaxLength(512)] string Password, bool Admin);
    private sealed record Account(Guid Id, string Email, string PasswordHash, bool IsSuperadmin);
    public sealed record SessionUser(string Email, bool IsSuperadmin, Guid AccountId = default);

    private IActionResult Reply(int status, string message, SessionUser? user = null) =>
        StatusCode(status, new ApiResponse<SessionUser>(status < 400, message, user, [], HttpContext.TraceIdentifier));

    private static CommandDefinition Procedure(string name, object args, CancellationToken token) =>
        new("dbo." + name, args, commandType: CommandType.StoredProcedure, cancellationToken: token);

    internal static byte[] Digest(string token) => SHA256.HashData(Encoding.UTF8.GetBytes(token));
    private CookieOptions Options() => new() { HttpOnly = true, Secure = !environment.IsDevelopment() || Request.IsHttps,
        SameSite = SameSiteMode.Strict, Path = "/api" };

    [HttpPost("login"), AllowAnonymous, EnableRateLimiting("login")]
    public async Task<IActionResult> Login(LoginRequest request, CancellationToken token)
    {
        if (Request.Headers["X-Seller-Request"] != "1") return Reply(400, "Request tidak valid.");
        using var db = connections.Create();
        var account = await db.QuerySingleOrDefaultAsync<Account>(Procedure("LoginAccounts_Find",
            new { Email = request.Email.Trim().ToLowerInvariant() }, token));
        var verified = Hasher.VerifyHashedPassword(HashContext, account?.PasswordHash ?? DummyHash, request.Password);
        if (account == null || verified == PasswordVerificationResult.Failed || request.Admin != account.IsSuperadmin)
            return Reply(401, "Email atau password tidak sesuai untuk area ini.");
        var secret = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        await db.ExecuteAsync(Procedure("LoginSessions_Create", new { AccountId = account.Id, TokenHash = Digest(secret) }, token));
        Response.Cookies.Delete(CookieName, new CookieOptions { Path = "/api/auth" });
        Response.Cookies.Append(CookieName, secret, Options());
        return Reply(200, "Login berhasil.", new(account.Email, account.IsSuperadmin, account.Id));
    }

    [HttpGet("me"), Authorize(AuthenticationSchemes = SessionHandler.SchemeName)]
    public IActionResult Me()
    {
        return Reply(200, "OK", new(User.Identity!.Name!, User.HasClaim("isSuperadmin", "True"),
            Guid.Parse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value)));
    }

    [HttpPost("logout"), AllowAnonymous]
    public async Task<IActionResult> Logout(CancellationToken token)
    {
        if (Request.Headers["X-Seller-Request"] != "1") return Reply(400, "Request tidak valid.");
        if (Request.Cookies.TryGetValue(CookieName, out var secret))
        {
            using var db = connections.Create();
            await db.ExecuteAsync(Procedure("LoginSessions_Delete", new { TokenHash = Digest(secret) }, token));
        }
        Response.Cookies.Delete(CookieName, Options());
        Response.Cookies.Delete(CookieName, new CookieOptions { Path = "/api/auth" });
        return Reply(200, "Logout berhasil.");
    }
}
