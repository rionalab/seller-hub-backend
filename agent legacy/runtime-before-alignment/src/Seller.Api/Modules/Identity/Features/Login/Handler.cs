using Seller.Api.Shared.Responses;

namespace Seller.Api.Modules.Identity.Features.Login;

public sealed class Handler
{
    public string Handle(Request request)
    {
        ArgumentNullException.ThrowIfNull(request);
        return AppMessages.LoginNotImplemented;
    }
}
