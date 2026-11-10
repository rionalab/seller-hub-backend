using Seller.Api.Common.Configuration;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace Seller.Api.Infrastructure.Persistence;

public sealed class SqlConnectionFactory(IOptions<DatabaseOptions> options)
{
    public SqlConnection Create() => new(options.Value.Backend);
}
