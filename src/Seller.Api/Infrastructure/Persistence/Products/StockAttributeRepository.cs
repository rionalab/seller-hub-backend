using System.Data;
using System.Text.Json;
using Dapper;
using Microsoft.Data.SqlClient;
using Seller.Api.Features.Products;

namespace Seller.Api.Infrastructure.Persistence.Products;

public sealed class StockAttributeRepository(SqlConnectionFactory connections)
{
    public Task<JsonElement> Execute(object parameters,CancellationToken ct) => Read("dbo.StockAttributes_Execute",parameters,ct);
    public Task<JsonElement> Inventory(object parameters,CancellationToken ct) => Read("dbo.Inventory_Execute",parameters,ct);
    private async Task<JsonElement> Read(string procedure,object parameters,CancellationToken ct)
    {
        using var db=connections.Create();
        try {
            var json=await db.QuerySingleAsync<string>(new CommandDefinition(procedure,parameters,commandType:CommandType.StoredProcedure,cancellationToken:ct));
            return JsonSerializer.Deserialize<JsonElement>(json);
        } catch(SqlException e) when(e.Number is 50400 or 50403 or 50404 or 50409){throw new ProductException(e.Number-50000);}
        catch(SqlException e) when(e.Number is 2601 or 2627){throw new ProductException(409);}
    }
}
