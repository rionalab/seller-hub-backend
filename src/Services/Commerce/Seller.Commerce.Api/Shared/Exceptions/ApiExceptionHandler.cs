using Microsoft.AspNetCore.Diagnostics;

using Seller.Commerce.Api.Shared.Responses;

namespace Seller.Commerce.Api.Shared.Exceptions;

public sealed class ApiExceptionHandler(ILogger<ApiExceptionHandler> logger) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(HttpContext context, Exception exception, CancellationToken cancellationToken)
    {
        if (exception is OperationCanceledException && context.RequestAborted.IsCancellationRequested)
            return false;
        logger.LogError("Request failed. ExceptionType={ExceptionType} TraceId={TraceId}",
            exception.GetType().Name, context.TraceIdentifier);
        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await context.Response.WriteAsJsonAsync(ApiErrors.Create(context, 500), cancellationToken);
        return true;
    }
}
