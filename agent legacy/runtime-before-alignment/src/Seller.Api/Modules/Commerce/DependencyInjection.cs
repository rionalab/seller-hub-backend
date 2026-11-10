using Seller.Api.Modules.Commerce.Features.SystemChecks;
using Seller.Api.Modules.Commerce.Features.SystemChecks.Get;

namespace Seller.Api.Modules.Commerce;

internal static class DependencyInjection
{
    internal static IServiceCollection AddCommerceModule(this IServiceCollection services)
    {
        services.AddScoped<ISystemChecksRepository, SystemChecksRepository>();
        services.AddScoped<Handler>();
        return services;
    }
}
