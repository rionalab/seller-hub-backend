namespace Seller.Backend.Api.Features.SystemChecks.Get;

public sealed class UseCase(ISystemChecksRepository repository)
{
    public Task<SystemCheckResponse> ExecuteAsync(CancellationToken cancellationToken) =>
        repository.GetAsync(cancellationToken);
}
