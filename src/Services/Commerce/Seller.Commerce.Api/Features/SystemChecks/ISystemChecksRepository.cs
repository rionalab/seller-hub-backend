namespace Seller.Commerce.Api.Features.SystemChecks;

public sealed record SystemCheckResponse(string Status, DateTime CheckedAtUtc);
public interface ISystemChecksRepository
{
    Task<SystemCheckResponse> GetAsync(CancellationToken cancellationToken);
}
