namespace Seller.Commerce.Api.Features.SystemChecks.Get;

public sealed class Handler(ISystemChecksRepository repository)
{
    public Task<SystemCheckResponse> HandleAsync(CancellationToken cancellationToken) =>
        repository.GetAsync(cancellationToken);
}
