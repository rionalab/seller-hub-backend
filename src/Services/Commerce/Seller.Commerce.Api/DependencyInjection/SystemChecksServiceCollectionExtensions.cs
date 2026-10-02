using Seller.Commerce.Api.Features.SystemChecks;
using Seller.Commerce.Api.Features.SystemChecks.Get;

namespace Seller.Commerce.Api.DependencyInjection;

internal static class SystemChecksServiceCollectionExtensions
{
    internal static IServiceCollection AddSystemChecksFeature(this IServiceCollection services)
    {
        services.AddScoped<ISystemChecksRepository, SystemChecksRepository>();
        services.AddScoped<Handler>();
        return services;
    }
}
