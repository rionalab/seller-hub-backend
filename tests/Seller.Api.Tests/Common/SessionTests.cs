using System.Net;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.DependencyInjection;
using Seller.Api.Features.Login;

namespace Seller.Api.Tests.Common;

[Route("api/test/session")]
public sealed class SessionProbeController : ControllerBase
{
    [HttpGet, HttpPost]
    public IActionResult Read() => Ok(User.Identity?.Name);
}

public sealed class SessionTests
{
    private sealed class Reader : ISessionReader
    {
        public bool Active { get; set; } = true;
        public Task<LoginController.SessionUser?> ReadAsync(byte[] tokenHash, CancellationToken token)
        {
            Assert.Equal(SHA256.HashData(Encoding.UTF8.GetBytes(new string('A', 64))), tokenHash);
            return Task.FromResult<LoginController.SessionUser?>(Active ? new("seller@example.test", false) : null);
        }
    }

    [Theory]
    [InlineData("/api/test/session")]
    [InlineData("/api/auth/me")]
    public async Task SessionIsCheckedOnEveryRequest(string path)
    {
        var reader = new Reader();
        await using var api = new ApiFactory();
        using var host = api.WithWebHostBuilder(builder => builder.ConfigureServices(services =>
            services.AddSingleton<ISessionReader>(reader)));
        using var client = host.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync(path)).StatusCode);
        client.DefaultRequestHeaders.Add("Cookie", "seller.session=" + new string('A', 64));
        Assert.Contains("seller@example.test", await client.GetStringAsync(path));
        client.DefaultRequestHeaders.Authorization = new("Bearer", "invalid");
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync(path)).StatusCode);
        client.DefaultRequestHeaders.Authorization = null;
        if (path == "/api/test/session")
        {
            Assert.Equal(HttpStatusCode.Unauthorized, (await client.PostAsync(path, null)).StatusCode);
            client.DefaultRequestHeaders.Add("X-Seller-Request", "1");
            Assert.Equal(HttpStatusCode.OK, (await client.PostAsync(path, null)).StatusCode);
        }
        reader.Active = false;
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync(path)).StatusCode);
    }
}
