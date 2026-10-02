using FluentValidation;
using Seller.Api.Modules.Identity.Features.Login;

namespace Seller.Api.Modules.Identity;

public static class DependencyInjection
{
    public static IServiceCollection AddIdentityModule(this IServiceCollection services)
    {
        services.Configure<RouteHandlerOptions>(options => options.ThrowOnBadRequest = false);
        services.AddScoped<IValidator<Request>, Validator>();
        services.AddScoped<Handler>();
        return services;
    }
}
