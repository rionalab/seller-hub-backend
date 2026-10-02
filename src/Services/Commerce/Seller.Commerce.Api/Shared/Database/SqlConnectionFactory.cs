using Seller.Commerce.Api.Shared.Configuration;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace Seller.Commerce.Api.Shared.Database;

public sealed class SqlConnectionFactory(IOptions<DatabaseOptions> options)
{
    public SqlConnection Create() => new(options.Value.Backend);
}
