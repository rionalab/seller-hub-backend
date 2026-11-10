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
using Seller.Api.Common.Responses;

namespace Seller.Api.Tests.Common;

public sealed class ApiFactory : WebApplicationFactory<Program>
{
    public static readonly SymmetricSecurityKey SigningKey = new(System.Security.Cryptography.RandomNumberGenerator.GetBytes(64));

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
            services.AddControllers().AddApplicationPart(typeof(FoundationProbeController).Assembly);
            services.AddAuthorization(options => options.AddPolicy("FoundationProbe", policy => policy.RequireClaim("scope", "foundation.test")));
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

}
