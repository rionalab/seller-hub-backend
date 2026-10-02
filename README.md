# Seller Hub Backend

.NET 10 backend base derived from [rionalab/dotnet-backend-starter](https://github.com/rionalab/dotnet-backend-starter), for the new Seller migration project. PUVA is only a reference for backend conventions. See [provenance and decisions](docs/adr/0001-backend-foundation.md).

Modular monolith: one Seller.Api host with Identity and Commerce modules. Minimal APIs + Vertical Slice + pragmatic Clean boundaries. Dapper/SQL Server stored procedures only. JWT deny-by-default, centralized messages/errors, separate DbUp migration tool, version-ready lowercase routes.

## Start
Lihat [TODO dan status implementasi](docs/TODO.md) untuk progres dari panduan AI, scaffolding, database, Identity/Auth sampai WhatsApp dan Platform Admin.

Prerequisites: .NET SDK 10.0.400 (or a later 10.0.4xx patch), running local SQL Server and HTTPS OIDC issuer.

1. Run the interactive database setup once from CMD at the repository root:

   scripts\setup-db.bat

   Follow the prompts for server, database, local certificate trust and creating a missing database. Confirm the target. The wizard runs migrations and saves the API and migrator connections in User Secrets outside the repository. No connection-string commands to memorize. Default: localhost / SellerCommerceDb / Windows Authentication. See [database onboarding and troubleshooting](docs/DATABASE.md).

2. Configure JWT separately through User Secrets:

   dotnet user-secrets set "Authentication:Authority" "<https-issuer>" --project src/Seller.Api

   dotnet user-secrets set "Authentication:Audience" "<api-audience>" --project src/Seller.Api

   For future SQL migrations, run scripts\deploy-db.bat; it reuses the saved migrator connection. API startup never deploys a database.
3. Run scripts\run.bat from the repository root for local development at http://localhost:5080. GET /health is liveness only; it does not check SQL connectivity.
4. Import [Postman collection](docs/postman/Seller.Commerce.postman_collection.json), set accessToken to a real JWT containing backend.read scope, then GET /api/v1/system-checks.

No credentials or default tokens are included. Configure Cors:AllowedOrigins and AllowedHosts for deployment. Use environment keys Authentication__Authority, Authentication__Audience and ConnectionStrings__Backend outside local development.

## Verify
- scripts\build.bat: Release build.
- scripts\test.bat: database setup script checks plus HTTP/JWT tests with stub persistence.
- scripts\generate-contract.bat: regenerate docs/openapi.json from the actual application.
- dotnet restore Seller.slnx --locked-mode: reproducible package resolution.
- dotnet list Seller.slnx package --vulnerable --include-transitive: dependency audit.

Equivalent dotnet commands can be used on other operating systems. See [verification gaps](docs/SECURITY-REVIEW.md); SQL Server and real issuer verification remain deployment gates.

The initial product direction is WhatsApp-first commerce, with Products, Customers, Carts and Orders. Their folders currently hold scope notes; business APIs are the next implementation work. Future WA/AI functionality stays behind module contracts; no separate service is required and AI has no direct database access.

Use scripts\run-watch.bat for development with Hot Reload. All batch entry points live in scripts/ and resolve the repository root from their own location. From inside scripts/, run run.bat or run-watch.bat directly.

## Local login debugging
Select Seller.Api as the only Visual Studio startup project and use profile Seller.Api. Both modules run at http://localhost:5080. POST /api/v1/authentications remains Development-only and returns 400 or 501, not a token. See [Auth step 1](docs/AUTH-STEP-01.md). scripts\\run-identity.bat is a compatibility alias for scripts\\run.bat, not another service.

Existing API/migrator User Secrets IDs, database name and DbUp journal are preserved. Do not recreate your database or secrets just because paths changed.

## Layout
- src/Seller.Api/Modules/Identity/Features/Login: login request validation and placeholder handler.
- src/Seller.Api/Modules/Commerce/Features/SystemChecks: endpoint group, feature contract, persistence and Get/Endpoint + Handler.
- src/Seller.Api/DependencyInjection: application-wide registrations; Modules/{Module}/DependencyInjection.cs owns module registrations.
- src/Seller.Api/Shared: responses, exceptions, database, configuration and validation.
- src/Seller.Database: versioned SQL and separate migration executable.
- tests/Seller.Api.Tests/Modules: Identity and Commerce HTTP tests in one project.
- docs and .agents: maintained guidance inherited from the starter.

Start with [PRODUCT](docs/PRODUCT.md), [ARCHITECTURE](docs/ARCHITECTURE.md), [API-CONTRACT](docs/API-CONTRACT.md), [CODING-STANDARDS](docs/CODING-STANDARDS.md) and [SECURITY](docs/SECURITY.md).
