using System.Net;
using System.Net.Http.Json;
using System.Text;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Configuration;
using Microsoft.AspNetCore.Mvc.Testing;
using Seller.Api.Shared.Responses;

namespace Seller.Api.Tests.Modules.Identity;

public sealed class LoginTests
{
    [Theory]
    [InlineData("", "test-password")]
    [InlineData("tester", "")]
    [InlineData(null, null)]
    [InlineData("  ", "test-password")]
    public async Task MissingInputReturnsValidationErrors(string? username, string? password)
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient(new WebApplicationFactoryClientOptions { BaseAddress = new Uri("https://localhost") });
        var response = await client.PostAsJsonAsync("/api/v1/authentications", new { username, password });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.False(body!.Success);
        Assert.NotEmpty(body.Errors);
    }

    [Fact]
    public async Task ValidInputDoesNotAuthenticateOrEchoCredentials()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/v1/authentications",
            new { username = "debug-user", password = "debug-password-only" });
        Assert.Equal(HttpStatusCode.NotImplemented, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.False(body!.Success);
        Assert.Null(body.Data);
        Assert.Equal(AppMessages.LoginNotImplemented, body.Message);
        Assert.DoesNotContain("debug-password-only", await response.Content.ReadAsStringAsync());
        Assert.False(response.Headers.Contains("Set-Cookie"));
        Assert.True(response.Headers.CacheControl!.NoStore);
    }

    [Theory]
    [InlineData(101, 10)]
    [InlineData(10, 257)]
    public async Task OverlongInputIsRejected(int usernameLength, int passwordLength)
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/v1/authentications",
            new { username = new string('u', usernameLength), password = new string('p', passwordLength) });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task MalformedJsonReturnsEnvelope()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        var response = await client.PostAsync("/api/v1/authentications",
            new StringContent("{", Encoding.UTF8, "application/json"));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.False(body!.Success);
    }

    [Fact]
    public async Task PlaceholderIsNotExposedInProduction()
    {
        await using var factory = CreateFactory("Production");
        using var client = factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/v1/authentications",
            new { username = "tester", password = "test-password" });
        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    private static WebApplicationFactory<Program> CreateFactory(string environment = "Development") =>
        new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment(environment);
            builder.ConfigureAppConfiguration((_, configuration) => configuration.AddInMemoryCollection(
                new Dictionary<string, string?>
                {
                    ["Authentication:Authority"] = "https://issuer.example.test",
                    ["Authentication:Audience"] = "seller-migration-backend",
                    ["ConnectionStrings:Backend"] = "Server=unused;Database=unused;Integrated Security=true"
                }));
        });
}
