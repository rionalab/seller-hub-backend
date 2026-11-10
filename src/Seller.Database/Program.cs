using System.Reflection;
using DbUp;
using Seller.Database;

var connectionString = Environment.GetEnvironmentVariable("SELLER_BACKEND_DB_CONNECTION");
if (string.IsNullOrWhiteSpace(connectionString))
{
    Console.Error.WriteLine("SELLER_BACKEND_DB_CONNECTION is required.");
    return 1;
}
if (args.Any(argument => argument != "--ensure-database"))
{
    Console.Error.WriteLine("Supported option: --ensure-database");
    return 1;
}
try
{
    if (args.Contains("--ensure-database"))
        EnsureDatabase.For.SqlDatabase(connectionString);

    var result = DeployChanges.To.SqlDatabase(connectionString)
        .WithScriptsEmbeddedInAssembly(Assembly.GetExecutingAssembly())
        .WithScriptNameComparer(new MigrationScriptComparer())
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
}
catch (Exception)
{
    Console.Error.WriteLine("Database setup failed. Check server availability, credentials and create/migrate permissions.");
    return 1;
}
