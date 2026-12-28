using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Api.Common.Configuration;
using Seller.Api.Common.Exceptions;
using Seller.Api.Common.Responses;
using Seller.Api.Infrastructure.Persistence;
using Seller.Api.Features.Login;
using AuthOptions = Seller.Api.Common.Configuration.AuthenticationOptions;

var builder = WebApplication.CreateBuilder(args);
builder.WebHost.ConfigureKestrel(options => options.Limits.MaxRequestBodySize = 1_048_576);
builder.Services.AddOptions<AuthOptions>().BindConfiguration("Authentication")
    .Validate(options => Uri.TryCreate(options.Authority, UriKind.Absolute, out var uri) && uri.Scheme == "https",
        "Authentication:Authority must be an HTTPS issuer.")
    .Validate(options => !string.IsNullOrWhiteSpace(options.Audience), "Authentication:Audience is required.")
    .ValidateOnStart();
builder.Services.AddOptions<DatabaseOptions>().BindConfiguration("ConnectionStrings")
    .Validate(options => !string.IsNullOrWhiteSpace(options.Backend), "ConnectionStrings:Backend is required.")
    .ValidateOnStart();
builder.Services.AddScoped<Seller.Api.Infrastructure.Persistence.Products.StockAttributeRepository>();
builder.Services.AddScoped<ISessionReader, SqlSessionReader>();
builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<Seller.Api.Common.Security.ICurrentUser, Seller.Api.Common.Security.HttpCurrentUser>();
builder.Services.AddScoped<Seller.Api.Features.Stores.Repositories.IStoreRepository, Seller.Api.Infrastructure.Persistence.Stores.StoreRepository>();
builder.Services.AddScoped<Seller.Api.Features.Stores.Repositories.IInvitationMail, Seller.Api.Infrastructure.Integrations.InvitationMail>();
builder.Services.AddScoped<Seller.Api.Features.Stores.ManageAccess.ManageAccessUseCase>();
builder.Services.AddScoped<Seller.Api.Features.Products.Repositories.IProductRepository, Seller.Api.Infrastructure.Persistence.Products.ProductRepository>();
builder.Services.AddScoped<Seller.Api.Features.Products.ManageProducts.ManageProductsUseCase>();
builder.Services.AddAuthentication("Api")
    .AddPolicyScheme("Api", null, options => options.ForwardDefaultSelector = context =>
        context.Request.Path.StartsWithSegments("/api") &&
        context.Request.Cookies.ContainsKey(SessionHandler.CookieName) &&
        !context.Request.Headers.ContainsKey("Authorization") &&
        context.GetEndpoint()?.Metadata.GetMetadata<IAllowAnonymous>() == null
            ? SessionHandler.SchemeName
            : JwtBearerDefaults.AuthenticationScheme)
    .AddScheme<Microsoft.AspNetCore.Authentication.AuthenticationSchemeOptions, SessionHandler>(
        SessionHandler.SchemeName, _ => { })
    .AddJwtBearer(options =>
{
    options.Authority = builder.Configuration["Authentication:Authority"];
    options.Audience = builder.Configuration["Authentication:Audience"];
    options.RequireHttpsMetadata = true;
    options.MapInboundClaims = false;
    options.IncludeErrorDetails = false;
    options.TokenValidationParameters.ValidateIssuer = true;
    options.TokenValidationParameters.ValidateAudience = true;
    options.TokenValidationParameters.ValidateLifetime = true;
    options.TokenValidationParameters.ValidateIssuerSigningKey = true;
    options.TokenValidationParameters.ClockSkew = TimeSpan.FromSeconds(30);
});
builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy = new AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build();

});
builder.Services.AddExceptionHandler<ApiExceptionHandler>();
builder.Services.AddProblemDetails();
builder.Services.AddOpenApi();

builder.Services.AddCors(options => options.AddDefaultPolicy(policy =>
{
    var origins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
    if (origins.Length > 0)
        policy.WithOrigins(origins).AllowAnyHeader().WithMethods("GET");
}));
builder.Services.AddRateLimiter(options =>
{
    options.AddPolicy("invitations", context => RateLimitPartition.GetFixedWindowLimiter(
        context.Connection.RemoteIpAddress?.ToString() ?? "unknown",
        _ => new FixedWindowRateLimiterOptions { PermitLimit = 30, Window = TimeSpan.FromMinutes(1) }));
    options.AddPolicy("login", context => RateLimitPartition.GetFixedWindowLimiter(
        context.Connection.RemoteIpAddress?.ToString() ?? "unknown",
        _ => new FixedWindowRateLimiterOptions { PermitLimit = 10, Window = TimeSpan.FromMinutes(1) }));
    options.RejectionStatusCode = 429;
    options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(_ =>
        RateLimitPartition.GetFixedWindowLimiter("global", _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = 100, Window = TimeSpan.FromMinutes(1), QueueLimit = 0, AutoReplenishment = true
        }));
});
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddControllers().ConfigureApiBehaviorOptions(options =>
{
    options.InvalidModelStateResponseFactory = context => new BadRequestObjectResult(
        new ApiResponse<object>(false, AppMessages.Invalid, null,
            context.ModelState.Where(entry => entry.Value?.Errors.Count > 0)
                .Select(entry => new ApiError("Validation", entry.Key, AppMessages.Invalid)).ToArray(),
            context.HttpContext.TraceIdentifier));
    options.SuppressMapClientErrors = true;
});

var app = builder.Build();
if (args.FirstOrDefault() == "provision-login")
{
    await Seller.Api.Features.Login.ProvisionLogin.RunAsync(app.Services.GetRequiredService<SqlConnectionFactory>(), args);
    return;
}
app.UseExceptionHandler();
app.UseStatusCodePages(async context =>
    await context.HttpContext.Response.WriteAsJsonAsync(
        ApiErrors.Create(context.HttpContext, context.HttpContext.Response.StatusCode),
        context.HttpContext.RequestAborted));
if (!app.Environment.IsDevelopment())
{
    app.UseHsts();
    app.UseHttpsRedirection();
}
app.Use(async (context, next) =>
{
    context.Response.Headers["X-Content-Type-Options"] = "nosniff";
    context.Response.Headers["Cache-Control"] = "no-store";
    await next(context);
});
app.UseRouting();
app.UseCors();
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
}
app.MapControllers();
app.Run();

public partial class Program;
