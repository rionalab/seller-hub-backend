using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace Seller.Backend.Api.Infrastructure;

public sealed class SqlConnectionFactory(IOptions<DatabaseOptions> options)
{
    public SqlConnection Create() => new(options.Value.Backend);
}
