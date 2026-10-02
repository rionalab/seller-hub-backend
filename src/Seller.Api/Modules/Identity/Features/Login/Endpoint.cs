using FluentValidation;
using Seller.Api.Shared.Responses;

namespace Seller.Api.Modules.Identity.Features.Login;

public static class Endpoint
{
    public static void Map(RouteGroupBuilder group)
    {
        group.MapPost("", async (Request request, IValidator<Request> validator,
            Handler handler, HttpContext context, CancellationToken cancellationToken) =>
        {
            var validation = await validator.ValidateAsync(request, cancellationToken);
            if (!validation.IsValid)
            {
                var errors = validation.Errors.Select(failure =>
                    new ApiError(failure.ErrorCode, failure.PropertyName, failure.ErrorMessage)).ToArray();
                return Results.BadRequest(new ApiResponse<object>(
                    false, AppMessages.Invalid, null, errors, context.TraceIdentifier));
            }

            var message = handler.Handle(request);
            return Results.Json(new ApiResponse<object>(
                false, message, null, [], context.TraceIdentifier), statusCode: 501);
        })
        .AllowAnonymous()
        .WithName("Authentications_Login")
        .Produces<ApiResponse<object>>(400)
        .Produces<ApiResponse<object>>(501);
    }
}
