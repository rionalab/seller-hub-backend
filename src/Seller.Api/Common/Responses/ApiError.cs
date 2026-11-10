namespace Seller.Api.Common.Responses;

public sealed record ApiError(string Code, string? Field, string Message);
