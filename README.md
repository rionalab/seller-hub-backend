# Seller Migration Backend

.NET 10 backend base derived from [rionalab/dotnet-backend-starter](https://github.com/rionalab/dotnet-backend-starter), for the new Seller migration project. PUVA is only a reference for backend conventions. See [provenance and decisions](docs/adr/0001-backend-foundation.md).

Controllers + Vertical Slice + pragmatic Clean boundaries. Dapper/SQL Server stored procedures only. JWT deny-by-default, centralized messages/errors, separate DbUp migration tool, version-ready lowercase routes.

## Start
Prerequisites: .NET SDK 10.0.400 (or a later 10.0.4xx patch), SQL Server database and HTTPS OIDC issuer.

1. Configure the API through User Secrets:

   dotnet user-secrets set "Authentication:Authority" "<https-issuer>" --project src/Seller.Backend.Api

   dotnet user-secrets set "Authentication:Audience" "<api-audience>" --project src/Seller.Backend.Api

   dotnet user-secrets set "ConnectionStrings:Backend" "<runtime-connection-string>" --project src/Seller.Backend.Api

2. Set SELLER_BACKEND_DB_CONNECTION privately for the migration identity and run deploy-db.bat. Read [database notes](docs/DATABASE.md). API startup never deploys a database.
3. Run run.bat for local development at http://localhost:5080. GET /health is liveness only; it does not check SQL connectivity.
4. Import [Postman collection](docs/postman/Seller.Backend.postman_collection.json), set accessToken to a real JWT containing backend.read scope, then GET /api/v1/system-checks.

No credentials or default tokens are included. Configure Cors:AllowedOrigins and AllowedHosts for deployment. Use environment keys Authentication__Authority, Authentication__Audience and ConnectionStrings__Backend outside local development.

## Verify
- build.bat: Release build.
- test.bat: HTTP and JWT tests with stub persistence.
- generate-contract.bat: regenerate docs/openapi.json from the actual application.
- dotnet restore Seller.Backend.slnx --locked-mode: reproducible package resolution.
- dotnet list Seller.Backend.slnx package --vulnerable --include-transitive: dependency audit.

Equivalent dotnet commands can be used on other operating systems. See [verification gaps](docs/SECURITY-REVIEW.md); SQL Server and real issuer verification remain deployment gates.

## Layout
- src/Seller.Backend.Api/Features/SystemChecks: controller, feature contract, repository abstraction and Get/UseCase.
- src/Seller.Backend.Api/Infrastructure: Dapper implementation and configuration.
- src/Seller.Backend.Api/Common: response envelope and centralized errors.
- database/Seller.Backend.Database: versioned SQL and separate migration executable.
- tests/Seller.Backend.IntegrationTests: HTTP authentication/authorization and error tests.
- docs and .agents: maintained guidance inherited from the starter.

Start with [PRODUCT](docs/PRODUCT.md), [ARCHITECTURE](docs/ARCHITECTURE.md), [API-CONTRACT](docs/API-CONTRACT.md), [CODING-STANDARDS](docs/CODING-STANDARDS.md) and [SECURITY](docs/SECURITY.md).
