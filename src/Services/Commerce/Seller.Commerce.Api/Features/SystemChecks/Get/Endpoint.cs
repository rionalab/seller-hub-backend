using Seller.Commerce.Api.Shared.Responses;

namespace Seller.Commerce.Api.Features.SystemChecks.Get;

public static class Endpoint
{
    public static void Map(RouteGroupBuilder group)
    {
        group.MapGet("", async (Handler handler, HttpContext context, CancellationToken cancellationToken) =>
        {
            var response = await handler.HandleAsync(cancellationToken);
            return Results.Ok(new ApiResponse<SystemCheckResponse>(
                true, AppMessages.Success, response, [], context.TraceIdentifier));
        })
        .WithName("SystemChecks_Get")
        .Produces<ApiResponse<SystemCheckResponse>>()
        .Produces<ApiResponse<object>>(401)
        .Produces<ApiResponse<object>>(403)
        .Produces<ApiResponse<object>>(429)
        .Produces<ApiResponse<object>>(500);
    }
}
