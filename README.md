# Seller Migration Backend

.NET 10 backend base derived from [rionalab/dotnet-backend-starter](https://github.com/rionalab/dotnet-backend-starter), for the new Seller migration project. PUVA is only a reference for backend conventions. See [provenance and decisions](docs/adr/0001-backend-foundation.md).

Minimal APIs + Vertical Slice + pragmatic Clean boundaries. Dapper/SQL Server stored procedures only. JWT deny-by-default, centralized messages/errors, separate DbUp migration tool, version-ready lowercase routes.

## Start
Prerequisites: .NET SDK 10.0.400 (or a later 10.0.4xx patch), SQL Server database and HTTPS OIDC issuer.

1. Configure the API through User Secrets:

   dotnet user-secrets set "Authentication:Authority" "<https-issuer>" --project src/Services/Commerce/Seller.Commerce.Api

   dotnet user-secrets set "Authentication:Audience" "<api-audience>" --project src/Services/Commerce/Seller.Commerce.Api

   dotnet user-secrets set "ConnectionStrings:Backend" "<runtime-connection-string>" --project src/Services/Commerce/Seller.Commerce.Api

2. Set SELLER_BACKEND_DB_CONNECTION privately for the migration identity and run scripts\deploy-db.bat. Read [database notes](docs/DATABASE.md). API startup never deploys a database.
3. Run scripts\run.bat from the repository root for local development at http://localhost:5080. GET /health is liveness only; it does not check SQL connectivity.
4. Import [Postman collection](docs/postman/Seller.Commerce.postman_collection.json), set accessToken to a real JWT containing backend.read scope, then GET /api/v1/system-checks.

No credentials or default tokens are included. Configure Cors:AllowedOrigins and AllowedHosts for deployment. Use environment keys Authentication__Authority, Authentication__Audience and ConnectionStrings__Backend outside local development.

## Verify
- scripts\build.bat: Release build.
- scripts\test.bat: HTTP and JWT tests with stub persistence.
- scripts\generate-contract.bat: regenerate docs/openapi.json from the actual application.
- dotnet restore Seller.slnx --locked-mode: reproducible package resolution.
- dotnet list Seller.slnx package --vulnerable --include-transitive: dependency audit.

Equivalent dotnet commands can be used on other operating systems. See [verification gaps](docs/SECURITY-REVIEW.md); SQL Server and real issuer verification remain deployment gates.

The initial product direction is WhatsApp-first commerce, with Products, Customers, Carts and Orders. Their folders currently hold scope notes; business APIs are the next implementation work. The WA/AI service will call Commerce APIs and has no direct database access.

Use scripts\run-watch.bat for development with Hot Reload. All batch entry points live in scripts/ and resolve the repository root from their own location. From inside scripts/, run run.bat or run-watch.bat directly.

## Layout
- src/Services/Commerce/Seller.Commerce.Api/Features/SystemChecks: endpoint group, feature contract, persistence and Get/Endpoint + Handler.
- src/Services/Commerce/Seller.Commerce.Api/DependencyInjection: service and feature registrations.
- src/Services/Commerce/Seller.Commerce.Api/Shared: responses, exceptions, database, configuration and validation.
- src/Services/Commerce/Seller.Commerce.Database: versioned SQL and separate migration executable.
- tests/Services/Commerce/Seller.Commerce.Api.Tests: HTTP authentication/authorization and error tests.
- docs and .agents: maintained guidance inherited from the starter.

Start with [PRODUCT](docs/PRODUCT.md), [ARCHITECTURE](docs/ARCHITECTURE.md), [API-CONTRACT](docs/API-CONTRACT.md), [CODING-STANDARDS](docs/CODING-STANDARDS.md) and [SECURITY](docs/SECURITY.md).
