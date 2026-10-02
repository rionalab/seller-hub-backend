using FluentValidation;
using Seller.Api.Shared.Responses;

namespace Seller.Api.Modules.Identity.Features.Login;

public sealed class Validator : AbstractValidator<Request>
{
    public Validator()
    {
        RuleFor(request => request.Username)
            .Cascade(CascadeMode.Stop)
            .NotEmpty().WithMessage(AppMessages.UsernameRequired)
            .MaximumLength(100).WithMessage(AppMessages.UsernameTooLong);
        RuleFor(request => request.Password)
            .Cascade(CascadeMode.Stop)
            .NotEmpty().WithMessage(AppMessages.PasswordRequired)
            .MaximumLength(256).WithMessage(AppMessages.PasswordTooLong);
    }
}
