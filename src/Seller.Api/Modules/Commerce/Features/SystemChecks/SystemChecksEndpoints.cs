namespace Seller.Api.Modules.Commerce.Features.SystemChecks;

public static class SystemChecksEndpoints
{
    public static IEndpointRouteBuilder MapSystemChecksEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup("/api/v1/system-checks")
            .WithTags("SystemChecks")
            .RequireAuthorization("BackendRead");
        Get.Endpoint.Map(group);
        return endpoints;
    }
}
