using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Seller.Api.Common.Responses;

namespace Seller.Api.Tests.Common;

public sealed class FoundationTests
{
    [Fact]
    public async Task Get_WhenHealthRequested_ReturnsAnonymousLivenessAsync()
    {
        await using var factory = new ApiFactory();
        var response = await factory.CreateClient().GetAsync("/health");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task Get_WhenTokenMissing_ReturnsChallengeEnvelopeAsync()
    {
        await using var factory = new ApiFactory();
        var response = await factory.CreateClient().GetAsync("/test/foundation");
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
    public async Task Get_WhenTokenInvalid_ReturnsUnauthorizedAsync(string failure)
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", factory.Token(
            issuer: failure == "issuer" ? "https://other.example.test" : "https://issuer.example.test",
            audience: failure == "audience" ? "other" : "seller-migration-backend",
            expired: failure == "expiry", wrongSignature: failure == "signature"));
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/test/foundation")).StatusCode);
    }

    [Fact]
    public async Task Get_WhenPolicyMissing_ReturnsForbiddenAsync()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("other.read"));
        var response = await client.GetAsync("/test/foundation");
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal(AppMessages.Forbidden, (await response.Content.ReadFromJsonAsync<ApiResponse<object>>())!.Message);
    }

    [Fact]
    public async Task Get_WhenPolicySatisfied_ReturnsEnvelopeAsync()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("foundation.test"));
        var response = await client.GetAsync("/test/foundation");
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.True(body!.Success);
        Assert.Null(body.Data);
        Assert.Empty(body.Errors);
        Assert.NotEmpty(body.TraceId);
    }

    [Fact]
    public async Task Get_WhenUnhandledFailureOccurs_HidesDetailsAsync()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("foundation.test"));
        var response = await client.GetAsync("/test/foundation/failure");
        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        var text = await response.Content.ReadAsStringAsync();
        Assert.DoesNotContain("sensitive", text);
        Assert.Contains(AppMessages.Unexpected, text);
    }

    [Fact]
    public async Task Get_WhenRouteUnknown_ReturnsNotFoundEnvelopeAsync()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("foundation.test"));
        var response = await client.GetAsync("/api/v1/missing");
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal(AppMessages.NotFound, (await response.Content.ReadFromJsonAsync<ApiResponse<object>>())!.Message);
    }

    [Fact]
    public async Task Get_WhenLimitExceeded_ReturnsThrottleEnvelopeAsync()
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
    public async Task Get_WhenOpenApiRequested_ExcludesArchivedFeaturesAsync()
    {
        await using var factory = new ApiFactory();
        var response = await factory.CreateClient().GetAsync("/openapi/v1.json");
        response.EnsureSuccessStatusCode();
        var json = await response.Content.ReadAsStringAsync();
        Assert.Contains("/health", json);
        Assert.DoesNotContain("/api/v1/system-checks", json);
        Assert.DoesNotContain("/api/v1/authentications", json);

    }

    [Theory]
    [InlineData("/api/v1/system-checks")]
    [InlineData("/api/v1/authentications")]
    public async Task Request_WhenLegacyRouteRequested_IsUnavailableAsync(string path)
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token());
        var response = path.EndsWith("authentications")
            ? await client.PostAsJsonAsync(path, new { username = "test", password = "test" })
            : await client.GetAsync(path);
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task Post_WhenControllerInputInvalid_ReturnsValidationEnvelopeAsync()
    {
        await using var factory = new ApiFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", factory.Token("foundation.test"));
        var response = await client.PostAsJsonAsync("/test/foundation", new { name = "" });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var body = await response.Content.ReadFromJsonAsync<ApiResponse<object>>();
        Assert.False(body!.Success);
        Assert.NotEmpty(body.Errors);
    }
}
