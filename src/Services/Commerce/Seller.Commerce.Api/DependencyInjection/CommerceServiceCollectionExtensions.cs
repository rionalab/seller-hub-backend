using System.Threading.RateLimiting;
using FluentValidation;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Seller.Commerce.Api.Shared.Configuration;
using Seller.Commerce.Api.Shared.Database;
using Seller.Commerce.Api.Shared.Exceptions;
using AuthOptions = Seller.Commerce.Api.Shared.Configuration.AuthenticationOptions;

namespace Seller.Commerce.Api.DependencyInjection;

public static class CommerceServiceCollectionExtensions
{
    public static IServiceCollection AddCommerceApi(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddOptions<AuthOptions>().BindConfiguration("Authentication")
            .Validate(options => Uri.TryCreate(options.Authority, UriKind.Absolute, out var uri) && uri.Scheme == "https",
                "Authentication:Authority must be an HTTPS issuer.")
            .Validate(options => !string.IsNullOrWhiteSpace(options.Audience), "Authentication:Audience is required.")
            .ValidateOnStart();
        services.AddOptions<DatabaseOptions>().BindConfiguration("ConnectionStrings")
            .Validate(options => !string.IsNullOrWhiteSpace(options.Backend), "ConnectionStrings:Backend is required.")
            .ValidateOnStart();
        services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(options =>
        {
            options.Authority = configuration["Authentication:Authority"];
            options.Audience = configuration["Authentication:Audience"];
            options.RequireHttpsMetadata = true;
            options.MapInboundClaims = false;
            options.IncludeErrorDetails = false;
            options.TokenValidationParameters.ValidateIssuer = true;
            options.TokenValidationParameters.ValidateAudience = true;
            options.TokenValidationParameters.ValidateLifetime = true;
            options.TokenValidationParameters.ValidateIssuerSigningKey = true;
            options.TokenValidationParameters.ClockSkew = TimeSpan.FromSeconds(30);
        });
        services.AddAuthorization(options =>
        {
            options.FallbackPolicy = new AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build();
            options.AddPolicy("BackendRead", policy => policy.RequireAuthenticatedUser().RequireAssertion(context =>
                context.User.FindAll("scope").Any(claim =>
                    claim.Value.Split(' ', StringSplitOptions.RemoveEmptyEntries).Contains("backend.read"))));
        });
        services.AddExceptionHandler<ApiExceptionHandler>();
        services.AddProblemDetails();
        services.AddOpenApi();
        services.AddValidatorsFromAssembly(typeof(CommerceServiceCollectionExtensions).Assembly);
        services.AddCors(options => options.AddDefaultPolicy(policy =>
        {
            var origins = configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
            if (origins.Length > 0)
                policy.WithOrigins(origins).AllowAnyHeader().WithMethods("GET");
        }));
        services.AddRateLimiter(options =>
        {
            options.RejectionStatusCode = 429;
            options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(_ =>
                RateLimitPartition.GetFixedWindowLimiter("global", _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = 100, Window = TimeSpan.FromMinutes(1), QueueLimit = 0, AutoReplenishment = true
                }));
        });
        services.AddSingleton<SqlConnectionFactory>();
        services.AddSystemChecksFeature();
        return services;
    }
}
