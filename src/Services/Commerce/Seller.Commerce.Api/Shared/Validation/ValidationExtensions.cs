using FluentValidation.Results;
using Seller.Commerce.Api.Shared.Responses;

namespace Seller.Commerce.Api.Shared.Validation;

public static class ValidationExtensions
{
    public static ApiError[] ToApiErrors(this ValidationResult result) =>
        result.Errors.Select(failure =>
            new ApiError(failure.ErrorCode, failure.PropertyName, failure.ErrorMessage)).ToArray();
}
