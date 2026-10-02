using System.Data;
using Dapper;
using Seller.Commerce.Api.Shared.Database;

namespace Seller.Commerce.Api.Features.SystemChecks;

public sealed class SystemChecksRepository(SqlConnectionFactory factory) : ISystemChecksRepository
{
    public async Task<SystemCheckResponse> GetAsync(CancellationToken cancellationToken)
    {
        await using var connection = factory.Create();
        var command = new CommandDefinition("dbo.SystemChecks_Get", commandType: CommandType.StoredProcedure,
            commandTimeout: 15, cancellationToken: cancellationToken);
        var result = await connection.QuerySingleAsync<SystemCheckResponse>(command);
        return result with { CheckedAtUtc = DateTime.SpecifyKind(result.CheckedAtUtc, DateTimeKind.Utc) };
    }
}
