using System.Data;
using System.Net.Mail;
using System.Text;
using Dapper;
using Microsoft.AspNetCore.Identity;
using Seller.Api.Infrastructure.Persistence;

namespace Seller.Api.Features.Login;

internal static class ProvisionLogin
{
    internal static async Task RunAsync(SqlConnectionFactory connections, string[] args)
    {
        if (args.Length != 3 || args[2] is not ("seller" or "superadmin") ||
            !MailAddress.TryCreate(args[1], out var address) || address.Address != args[1] || args[1].Length > 254)
            throw new ArgumentException("Gunakan provision-login email seller|superadmin.");
        var password = new StringBuilder();
        if (Console.IsInputRedirected)
        {
            password.Append(Console.ReadLine());
        }
        else
        {
            Console.Write("Password (minimal 15 karakter): ");
            while (true)
            {
                var key = Console.ReadKey(intercept: true);
                if (key.Key == ConsoleKey.Enter) break;
                if (key.Key == ConsoleKey.Backspace && password.Length > 0) password.Length--;
                else if (!char.IsControl(key.KeyChar)) password.Append(key.KeyChar);
            }
            Console.WriteLine();
        }
        if (password.Length is < 15 or > 512) throw new ArgumentException("Panjang password harus 15-512 karakter.");
        using var db = connections.Create();
        await db.ExecuteAsync("dbo.LoginAccounts_Create", new {
            Email = args[1].ToLowerInvariant(),
            PasswordHash = new PasswordHasher<object>().HashPassword(new object(), password.ToString()),
            IsSuperadmin = args[2] == "superadmin"
        }, commandType: CommandType.StoredProcedure);
        Console.WriteLine("Akun dibuat.");
    }
}
