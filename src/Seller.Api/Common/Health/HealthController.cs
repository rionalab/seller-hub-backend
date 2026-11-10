using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Api.Common.Responses;

namespace Seller.Api.Common.Health;

[ApiController]
[Route("health")]
public sealed class HealthController : ControllerBase
{
    [HttpGet]
    [AllowAnonymous]
    public ApiResponse<HealthResponse> Get() =>
        new(true, AppMessages.Success, new HealthResponse("healthy"), [], HttpContext.TraceIdentifier);
}
