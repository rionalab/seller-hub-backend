using System.Reflection;
using DbUp;

var connectionString = Environment.GetEnvironmentVariable("SELLER_BACKEND_DB_CONNECTION");
if (string.IsNullOrWhiteSpace(connectionString))
{
    Console.Error.WriteLine("SELLER_BACKEND_DB_CONNECTION is required.");
    return 1;
}
var result = DeployChanges.To.SqlDatabase(connectionString)
    .WithScriptsEmbeddedInAssembly(Assembly.GetExecutingAssembly())
    .JournalToSqlTable("dbo", "SellerBackendSchemaVersions")
    .WithTransactionPerScript()
    .Build().PerformUpgrade();
if (!result.Successful)
{
    Console.Error.WriteLine("Database migration failed. Check database access and pending scripts.");
    return 1;
}
Console.WriteLine("Database migrations completed.");
return 0;
