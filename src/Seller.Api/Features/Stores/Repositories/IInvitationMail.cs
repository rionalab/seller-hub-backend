namespace Seller.Api.Features.Stores.Repositories;

public interface IInvitationMail
{
    void ValidateConfiguration();
    Task<bool> SendAsync(string email,string token,CancellationToken ct);
}
