# Architecture

## Structure aligned with PUVA
Use .NET 10 Minimal APIs and feature-based Vertical Slice with pragmatic Clean boundaries. The user's latest instruction explicitly selects PUVA's actual layout over the starter's controller default.

- src/Services/Commerce/Seller.Commerce.Api/Program.cs: HTTP pipeline and feature route registration.
- src/Services/Commerce/Seller.Commerce.Api/DependencyInjection/: service-wide and feature-specific registration.
- src/Services/Commerce/Seller.Commerce.Api/Features/{Feature}/{Operation}/: Endpoint.cs, Handler.cs, Request.cs and Validator.cs when input exists.
- src/Services/Commerce/Seller.Commerce.Api/Features/{Feature}/: endpoint group, DTOs, feature-owned contracts and persistence implementations where needed.
- src/Services/Commerce/Seller.Commerce.Api/Shared/: Responses, Exceptions, Database, Configuration and Validation.
- src/Services/Commerce/Seller.Commerce.Database/: separate DbUp executable and Scripts/*.sql.
- tests/Services/Commerce/Seller.Commerce.Api.Tests/: service-owned HTTP/JWT tests.
- docs/: product, API contract, coding standards, security and ADRs.
- .agents/skills/: repository workflows inherited from the starter and adapted to this layout.

## Flow and ownership
Endpoint -> validation when input exists -> Handler.HandleAsync -> feature persistence -> Dapper stored procedure.
Endpoints are thin; business rules live in handlers/domain, not transport. Keep SQL parameterized, CommandType.StoredProcedure and propagate CancellationToken.
The sample retains its small feature-owned repository interface for HTTP test isolation. This is not a generic repository framework.
Use FluentValidation as in PUVA when a feature has a request to validate. Do not create empty Request/Validator classes for zero-input SystemChecks.
Do not add MediatR, EF Core, AutoMapper or generic base handlers.
Shared must not depend on feature internals. No speculative aggregates or service-per-table architecture.

## Service boundaries
Commerce is the initial capability. Products, Customers, Carts and Orders are features in it, not independently deployed services.
A future separate WA/AI service calls Commerce APIs. It cannot query the Commerce database directly.
Other PUVA services, gateway, brokers, caches and realtime infrastructure are not copied.

## API and runtime
/api/v1/{plural-resources}; external OIDC/JWT bearer, deny-by-default authorization, explicit scope policy, centralized ApiResponse/AppMessages/errors.
Version prefix is implemented; multi-version negotiation is deferred.
Database deployment is explicit and separate from startup. Numbered embedded scripts and a migration journal, transaction per script.
Keep application credentials separate from deployment credentials.
See ADR 0002 for structural correction, PRODUCT.md for scope and SECURITY-REVIEW.md for verification limits.
