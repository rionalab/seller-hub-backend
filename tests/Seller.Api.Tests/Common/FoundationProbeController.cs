using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Api.Common.Responses;

namespace Seller.Api.Tests.Common;

/* Test-only controller: this assembly is never referenced by the application. */
[ApiController]
[Route("test/foundation")]
[Authorize(Policy = "FoundationProbe")]
public sealed class FoundationProbeController : ControllerBase
{
    [HttpGet]
    public ApiResponse<object> Get() => new(true, AppMessages.Success, null, [], HttpContext.TraceIdentifier);

    [HttpGet("failure")]
    public IActionResult Fail() => throw new InvalidOperationException("sensitive database details");

    [HttpPost]
    public IActionResult Post([FromBody] FoundationProbeRequest request) => Ok(request);
}
