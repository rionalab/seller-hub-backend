using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Backend.Api.Common;
using Seller.Backend.Api.Features.SystemChecks;
using Seller.Backend.Api.Features.SystemChecks.Get;
using Seller.Backend.Api.Infrastructure;
using AuthOptions = Seller.Backend.Api.Infrastructure.AuthenticationOptions;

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
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(options =>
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
    options.AddPolicy("BackendRead", policy => policy.RequireAuthenticatedUser().RequireAssertion(context =>
        context.User.FindAll("scope").Any(claim => claim.Value.Split(' ', StringSplitOptions.RemoveEmptyEntries).Contains("backend.read"))));
});
builder.Services.AddControllers().ConfigureApiBehaviorOptions(options =>
{
    options.InvalidModelStateResponseFactory = context =>
        new BadRequestObjectResult(ApiErrors.Create(context.HttpContext, 400));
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
    options.RejectionStatusCode = 429;
    options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(_ =>
        RateLimitPartition.GetFixedWindowLimiter("global", _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = 100, Window = TimeSpan.FromMinutes(1), QueueLimit = 0, AutoReplenishment = true
        }));
});
builder.Services.AddSingleton<SqlConnectionFactory>();
builder.Services.AddScoped<ISystemChecksRepository, SystemChecksRepository>();
builder.Services.AddScoped<UseCase>();

var app = builder.Build();
app.UseExceptionHandler();
app.UseStatusCodePages(async context =>
    await context.HttpContext.Response.WriteAsJsonAsync(
        ApiErrors.Create(context.HttpContext, context.HttpContext.Response.StatusCode)));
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
app.MapGet("/health", (HttpContext context) =>
    new ApiResponse<object>(true, AppMessages.Success, new { status = "healthy" }, [], context.TraceIdentifier))
    .AllowAnonymous();
if (app.Environment.IsDevelopment())
    app.MapOpenApi().AllowAnonymous();
app.MapControllers();
app.Run();

public partial class Program;
