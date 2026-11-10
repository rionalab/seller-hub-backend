namespace Seller.Api.Modules.Commerce.Features.SystemChecks;

public sealed record SystemCheckResponse(string Status, DateTime CheckedAtUtc);
public interface ISystemChecksRepository
{
    Task<SystemCheckResponse> GetAsync(CancellationToken cancellationToken);
}
