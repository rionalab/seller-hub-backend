using System.Data;
using Dapper;
using Seller.Api.Infrastructure.Persistence;

namespace Seller.Api.Features.Login;

public interface ISessionReader
{
    Task<LoginController.SessionUser?> ReadAsync(byte[] tokenHash, CancellationToken token);
}

public sealed class SqlSessionReader(SqlConnectionFactory connections) : ISessionReader
{
    public async Task<LoginController.SessionUser?> ReadAsync(byte[] tokenHash, CancellationToken token)
    {
        using var db = connections.Create();
        return await db.QuerySingleOrDefaultAsync<LoginController.SessionUser>(new CommandDefinition(
            "dbo.LoginSessions_Read", new { TokenHash = tokenHash },
            commandType: CommandType.StoredProcedure, cancellationToken: token));
    }
}
