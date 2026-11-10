using Seller.Database;

namespace Seller.Api.Tests.Infrastructure;

public sealed class MigrationScriptComparerTests
{
    [Fact]
    public void Compare_WhenLegacyAndNewPrefixesMixed_PreservesNumericOrder()
    {
        var names = new[] { "Seller.Commerce.Database.Scripts.0010-later.sql", "Seller.Commerce.Database.Scripts.0002-next.sql", "Seller.Commerce.Database.Scripts.001_SystemChecks_Get.sql" };
        Array.Sort(names, new MigrationScriptComparer());
        Assert.EndsWith("001_SystemChecks_Get.sql", names[0]);
        Assert.EndsWith("0002-next.sql", names[1]);
        Assert.EndsWith("0010-later.sql", names[2]);
    }
}
