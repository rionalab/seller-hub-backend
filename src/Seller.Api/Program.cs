using Seller.Api.Shared.Responses;
using Seller.Api.DependencyInjection;
using Seller.Api.Modules.Commerce;
using Seller.Api.Modules.Identity;

var builder = WebApplication.CreateBuilder(args);
builder.WebHost.ConfigureKestrel(options => options.Limits.MaxRequestBodySize = 1_048_576);
builder.Services.AddSellerApi(builder.Configuration);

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
{
    app.MapOpenApi().AllowAnonymous();
    app.MapIdentityEndpoints();
}
app.MapCommerceEndpoints();
app.Run();

public partial class Program;
