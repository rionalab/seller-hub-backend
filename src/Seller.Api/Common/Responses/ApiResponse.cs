namespace Seller.Api.Common.Responses;

public sealed record ApiResponse<T>(bool Success, string Message, T? Data, ApiError[] Errors, string TraceId);
