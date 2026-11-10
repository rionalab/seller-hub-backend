namespace Seller.Api.Common.Responses;

public static class ApiErrors
{
    public static ApiResponse<object> Create(HttpContext context, int status) =>
        new(false, status switch
        {
            400 => AppMessages.Invalid,
            401 => AppMessages.Unauthorized,
            403 => AppMessages.Forbidden,
            404 => AppMessages.NotFound,
            429 => AppMessages.Throttled,
            _ => AppMessages.Unexpected
        }, null, [], context.TraceIdentifier);
}
