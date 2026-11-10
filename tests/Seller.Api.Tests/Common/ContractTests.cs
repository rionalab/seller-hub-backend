using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;

namespace Seller.Api.Tests.Common;

public sealed class ContractTests
{
    [Fact]
    public async Task Get_WhenExportingContract_ContainsOnlyActiveRoutesAsync()
    {
        await using var factory = new WebApplicationFactory<Program>().WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment("Development");
            builder.ConfigureAppConfiguration((_, configuration) => configuration.AddInMemoryCollection(
                new Dictionary<string, string?>
                {
                    ["Authentication:Authority"] = "https://issuer.example.test",
                    ["Authentication:Audience"] = "seller-test",
                    ["ConnectionStrings:Backend"] = "Server=unused;Database=unused;Integrated Security=true"
                }));
        });
        using var client = factory.CreateClient();
        var json = await client.GetStringAsync("/openapi/v1.json");
        Assert.Contains("/health", json);
        Assert.DoesNotContain("/test/", json);
        Assert.DoesNotContain("/api/v1/system-checks", json);
        Assert.DoesNotContain("/api/v1/authentications", json);
        var output = Environment.GetEnvironmentVariable("SELLER_OPENAPI_OUTPUT");
        if (!string.IsNullOrWhiteSpace(output))
            await File.WriteAllTextAsync(output, json);
    }
}
