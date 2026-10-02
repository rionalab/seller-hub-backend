namespace Seller.Commerce.Api.Shared.Responses;

public sealed record ApiError(string Code, string? Field, string Message);
public sealed record ApiResponse<T>(bool Success, string Message, T? Data, ApiError[] Errors, string TraceId);
public static class AppMessages
{
    public const string Success = "Request completed.";
    public const string Invalid = "The request is invalid.";
    public const string Unauthorized = "Authentication is required.";
    public const string Forbidden = "Access is forbidden.";
    public const string NotFound = "Resource not found.";
    public const string Throttled = "Too many requests.";
    public const string Unexpected = "An unexpected error occurred.";
}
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
