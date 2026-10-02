using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Seller.Backend.Api.Common;
using Seller.Backend.Api.Features.SystemChecks.Get;

namespace Seller.Backend.Api.Features.SystemChecks;

[ApiController]
[Route("api/v1/system-checks")]
[Authorize(Policy = "BackendRead")]
public sealed class SystemChecksController(UseCase useCase) : ControllerBase
{
    [HttpGet]
    [ProducesResponseType<ApiResponse<SystemCheckResponse>>(200)]
    [ProducesResponseType<ApiResponse<object>>(401)]
    [ProducesResponseType<ApiResponse<object>>(403)]
    [ProducesResponseType<ApiResponse<object>>(429)]
    [ProducesResponseType<ApiResponse<object>>(500)]
    public async Task<ActionResult<ApiResponse<SystemCheckResponse>>> Get(CancellationToken cancellationToken)
    {
        var response = await useCase.ExecuteAsync(cancellationToken);
        return Ok(new ApiResponse<SystemCheckResponse>(true, AppMessages.Success, response, [], HttpContext.TraceIdentifier));
    }
}
