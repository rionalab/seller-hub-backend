using Seller.Api.Modules.Commerce.Features.SystemChecks;

namespace Seller.Api.Modules.Commerce;

public static class CommerceEndpoints
{
    public static IEndpointRouteBuilder MapCommerceEndpoints(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapSystemChecksEndpoints();
        return endpoints;
    }
}
