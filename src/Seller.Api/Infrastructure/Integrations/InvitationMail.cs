using System.Net.Mail;
using Seller.Api.Features.Stores.Repositories;

namespace Seller.Api.Infrastructure.Integrations;

public sealed class InvitationMail(IConfiguration configuration, IWebHostEnvironment environment, ILogger<InvitationMail> logger) : IInvitationMail
{
    public void ValidateConfiguration()
    {
        if (!environment.IsDevelopment() && (string.IsNullOrWhiteSpace(configuration["Invitations:PublicUrl"]) || string.IsNullOrWhiteSpace(configuration["Invitations:SmtpHost"])))
            throw new InvalidOperationException("Invitation mail is not configured.");
        var url = new Uri(configuration["Invitations:PublicUrl"] ?? "http://localhost:5173");
        if (!url.IsAbsoluteUri || (!environment.IsDevelopment() && url.Scheme != "https")) throw new InvalidOperationException("Invalid invitation URL.");
    }
    public async Task<bool> SendAsync(string email, string token, CancellationToken ct)
    {
        ValidateConfiguration();
        // Fragment keeps the secret out of HTTP access logs and referrers.
        var url = (configuration["Invitations:PublicUrl"] ?? "http://localhost:5173").TrimEnd('/') + "/invitations#" + token;
        using var message = new MailMessage(configuration["Invitations:From"] ?? "noreply@sellerhub.test", email, "Undangan Seller Hub",
            "Anda diundang menjadi pegawai toko. Buka tautan berikut dalam 24 jam. Jangan bagikan tautan ini.\n" + url);
        using var smtp = new SmtpClient(configuration["Invitations:SmtpHost"] ?? "127.0.0.1", configuration.GetValue("Invitations:SmtpPort", 1025))
        { EnableSsl = configuration.GetValue("Invitations:EnableSsl", !environment.IsDevelopment()), Timeout = 10000 };
        var username = configuration["Invitations:Username"];
        if (!string.IsNullOrEmpty(username)) smtp.Credentials = new System.Net.NetworkCredential(username, configuration["Invitations:Password"]);
        try { await smtp.SendMailAsync(message, ct); return true; }
        catch (SmtpException) { logger.LogWarning("Invitation delivery failed. Resend from store management. Trace {TraceId}", System.Diagnostics.Activity.Current?.TraceId); return false; }
    }
}
