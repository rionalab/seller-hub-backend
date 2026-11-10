using System.IdentityModel.Tokens.Jwt;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.IdentityModel.Protocols.OpenIdConnect;
using Microsoft.IdentityModel.Tokens;
using Seller.Api.Shared.Responses;
using Seller.Api.Modules.Commerce.Features.SystemChecks;

namespace Seller.Api.Tests;

public sealed class ApiFactory : WebApplicationFactory<Program>
{
    public static readonly SymmetricSecurityKey SigningKey = new(System.Security.Cryptography.RandomNumberGenerator.GetBytes(64));
    public bool FailRepository { get; set; }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Development");
        builder.ConfigureAppConfiguration((_, configuration) => configuration.AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Authentication:Authority"] = "https://issuer.example.test",
            ["Authentication:Audience"] = "seller-migration-backend",
            ["ConnectionStrings:Backend"] = "Server=unused;Database=unused;Integrated Security=true"
        }));
        builder.ConfigureServices(services =>
        {
            services.RemoveAll<ISystemChecksRepository>();
            services.AddSingleton<ISystemChecksRepository>(new StubRepository(this));
            services.PostConfigure<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme, options =>
            {
                options.Authority = null;
                options.Configuration = new OpenIdConnectConfiguration { Issuer = "https://issuer.example.test" };
                options.TokenValidationParameters.ValidIssuer = "https://issuer.example.test";
                options.TokenValidationParameters.ValidAudience = "seller-migration-backend";
                options.TokenValidationParameters.IssuerSigningKey = SigningKey;
            });
        });
    }

    public string Token(string scope = "backend.read", string issuer = "https://issuer.example.test",
        string audience = "seller-migration-backend", bool expired = false, bool wrongSignature = false)
    {
        var token = new JwtSecurityToken(issuer, audience,
            [new Claim("sub", "integration-test"), new Claim("scope", scope)],
            DateTime.UtcNow.AddHours(-2), expired ? DateTime.UtcNow.AddHours(-1) : DateTime.UtcNow.AddMinutes(5),
            new SigningCredentials(wrongSignature
                ? new SymmetricSecurityKey(System.Security.Cryptography.RandomNumberGenerator.GetBytes(64))
                : SigningKey, SecurityAlgorithms.HmacSha256));
        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    private sealed class StubRepository(ApiFactory factory) : ISystemChecksRepository
    {
        public Task<SystemCheckResponse> GetAsync(CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();
            if (factory.FailRepository)
                throw new InvalidOperationException("sensitive database details");
            return Task.FromResult(new SystemCheckResponse("healthy", DateTime.UtcNow));
        }
    }
}

public sealed class ApiTests
{
    [Fact]
    public async Task HealthIsAnonymousAndDoesNotAccessDatabase()
    {
        await using var factory = new ApiFactory { FailRepository = true };
        var response = await factory.CreateClient().GetAsync("/health");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task MissingTokenReturnsEnvelopeAndBearerChallenge()
    {
        await using var factory = new ApiFactory();
        var response = await factory.CreateClient().GetAsync("/api/v1/system-checks");
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        Assert.Contains(response.Headers.WwwAuthenticate, header => header.Scheme == "Bearer");
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.False(body!.Success);
        Assert.Equal(AppMessages.Unauthorized, body.Message);
        Assert.NotEmpty(body.TraceId);
    }

    [Theory]
    [InlineData("issuer")]
    [InlineData("audience")]
    [InlineData("expiry")]
    [InlineData("signature")]
    public async Task InvalidTokensAreRejected(string failure)
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", factory.Token(
            issuer: failure == "issuer" ? "https://other.example.test" : "https://issuer.example.test",
            audience: failure == "audience" ? "other" : "seller-migration-backend",
            expired: failure == "expiry", wrongSignature: failure == "signature"));
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/v1/system-checks")).StatusCode);
    }

    [Fact]
    public async Task AuthenticatedUserWithoutScopeIsForbidden()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("other.read"));
        var response = await client.GetAsync("/api/v1/system-checks");
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal(AppMessages.Forbidden, (await response.Content.ReadFromJsonAsync<ApiResponse<object>>())!.Message);
    }

    [Fact]
    public async Task AuthorizedRequestReturnsContract()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("other.read backend.read"));
        var response = await client.GetAsync("/api/v1/system-checks");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<SystemCheckResponse>>();
        Assert.True(body!.Success);
        Assert.Equal("healthy", body.Data!.Status);
        Assert.Empty(body.Errors);
        Assert.NotEmpty(body.TraceId);
    }

    [Fact]
    public async Task UnexpectedFailureDoesNotExposeDetails()
    {
        await using var factory = new ApiFactory { FailRepository = true };
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token());
        var response = await client.GetAsync("/api/v1/system-checks");
        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        var text = await response.Content.ReadAsStringAsync();
        Assert.DoesNotContain("sensitive", text);
        Assert.Contains(AppMessages.Unexpected, text);
    }

    [Fact]
    public async Task UnknownRouteUsesEnvelope()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token());
        var response = await client.GetAsync("/api/v1/missing");
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal(AppMessages.NotFound, (await response.Content.ReadFromJsonAsync<ApiResponse<object>>())!.Message);
    }

    [Fact]
    public async Task RateLimitUsesEnvelope()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        HttpResponseMessage? response = null;
        for (var requestNumber = 0; requestNumber < 101; requestNumber++)
        {
            response?.Dispose();
            response = await client.GetAsync("/health");
        }
        using (response)
        {
            Assert.Equal(HttpStatusCode.TooManyRequests, response!.StatusCode);
            Assert.Equal(AppMessages.Throttled, (await response.Content.ReadFromJsonAsync<ApiResponse<object>>())!.Message);
        }
    }

    [Fact]
    public async Task OpenApiDocumentsImplementedRoute()
    {
        await using var factory = new ApiFactory();
        var response = await factory.CreateClient().GetAsync("/openapi/v1.json");
        response.EnsureSuccessStatusCode();
        var json = await response.Content.ReadAsStringAsync();
        Assert.Contains("/api/v1/system-checks", json);
        Assert.Contains("/api/v1/authentications", json);
        var output = Environment.GetEnvironmentVariable("SELLER_OPENAPI_OUTPUT");
        if (!string.IsNullOrWhiteSpace(output))
            await File.WriteAllTextAsync(output, json);
    }
}
