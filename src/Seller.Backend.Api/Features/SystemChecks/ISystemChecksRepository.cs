namespace Seller.Backend.Api.Features.SystemChecks;

public sealed record SystemCheckResponse(string Status, DateTime CheckedAtUtc);
public interface ISystemChecksRepository
{
    Task<SystemCheckResponse> GetAsync(CancellationToken cancellationToken);
}
