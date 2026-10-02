namespace Seller.Api.Modules.Identity;

public static class IdentityEndpoints
{
    public static IEndpointRouteBuilder MapIdentityEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup("/api/v1/authentications").WithTags("Authentication");
        Features.Login.Endpoint.Map(group);
        return endpoints;
    }
}
