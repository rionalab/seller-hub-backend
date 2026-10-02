using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Options;

namespace Puva.Backend.Api.Infrastructure;

public sealed class SqlConnectionFactory(IOptions<DatabaseOptions> options)
{
    public SqlConnection Create() => new(options.Value.Backend);
}
