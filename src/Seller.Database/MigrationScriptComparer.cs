using System.Globalization;
using System.Text.RegularExpressions;

namespace Seller.Database;

public sealed class MigrationScriptComparer : IComparer<string>
{
    public int Compare(string? left, string? right)
    {
        var order = GetSequence(left).CompareTo(GetSequence(right));
        return order != 0 ? order : StringComparer.Ordinal.Compare(left, right);
    }

    private static int GetSequence(string? name)
    {
        var match = Regex.Match(name ?? "", @"(?:^|\.)(\d+)[_-]", RegexOptions.CultureInvariant);
        if (!match.Success)
            throw new InvalidOperationException("Migration resource requires a numeric prefix.");
        return int.Parse(match.Groups[1].Value, CultureInfo.InvariantCulture);
    }
}
