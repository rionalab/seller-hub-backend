# Architecture

## Modular monolith
One deployable ASP.NET Core API: Seller.Api. Identity and Commerce are modules, not separate services or startup projects. Keep Minimal APIs, Vertical Slice, pragmatic Clean boundaries and Dapper stored procedures. ADR 0003 supersedes the service topology from ADR 0002.

## Layout
- src/Seller.Api/Program.cs: one HTTP pipeline and module endpoint registration.
- src/Seller.Api/DependencyInjection/: application-wide configuration and infrastructure.
- src/Seller.Api/Modules/{Module}/DependencyInjection.cs: module registrations.
- src/Seller.Api/Modules/{Module}/{Module}Endpoints.cs: module route entry point.
- src/Seller.Api/Modules/Identity/Features/Login/: Endpoint, Request, Validator and Handler.
- src/Seller.Api/Modules/Commerce/Features/{Feature}/{Operation}/: business slices; SystemChecks is the implemented sample.
- src/Seller.Api/Modules/{Module}/Persistence/: add only when module-level persistence is actually shared. Keep existing feature-owned persistence near its feature.
- src/Seller.Api/Shared/: Responses, Exceptions, Database, Configuration and Validation. No business workflows here.
- src/Seller.Database/Scripts/{Module}/: versioned SQL in one separate DbUp migration executable, not a microservice.
- tests/Seller.Api.Tests/Modules/{Module}/: module tests against the same API.
- tests/Tooling/: local database wizard checks.
- scripts/: all batch entry points; docs/ and .agents/: maintained guidance.

## Flow and ownership
Endpoint -> Validator (when input exists) -> Handler -> feature/module persistence -> parameterized Dapper stored procedure.
Use CancellationToken for I/O. Synchronous validation-stage handlers need no artificial async.
Modules call explicit application contracts in-process, not each other's HTTP endpoints or persistence internals.
Identity owns accounts/authentication; Commerce owns products/customers/carts/orders. A shared database does not remove ownership or tenant checks.
No MediatR, generic repository, EF Core, speculative module folders, or additional Domain/Application/Infrastructure projects.
Future WhatsApp/AI starts as a module or in-process background worker when needed. No separate service is required. AI never gets direct SQL access.

## Runtime and compatibility
One startup project/profile Seller.Api, one local base URL http://localhost:5080, one User Secrets configuration.
Keep existing UserSecretsId seller-migration-backend-development and migrator UserSecretsId seller-hub-database-development. Existing saved settings remain valid.
Startup still requires Authentication:Authority, Authentication:Audience and ConnectionStrings:Backend. Login itself does not query SQL yet.
Commerce JWT validation, backend.read policy, CORS allowlist, global rate limit and exception handling remain active.
Development-only POST /api/v1/authentications returns 400 or 501; it does not issue tokens. Anonymous login is explicit. Outside Development this route is absent and anonymous requests are rejected by fallback authentication.
Role/permission integration and self-issued tokens remain future stages.

## Database migrations
One configured database (existing local default SellerCommerceDb remains unchanged); one journal dbo.SellerBackendSchemaVersions.
Migrations remain explicit, never API-startup deployment. Runtime and deployment accounts remain separate.
The moved 001_SystemChecks_Get.sql retains embedded LogicalName Seller.Commerce.Database.Scripts.001_SystemChecks_Get.sql so an existing journal still recognizes it. SQL contents are unchanged.
New scripts use globally increasing, zero-padded numbers across module folders. Never rename an already deployed resource identity or edit deployed SQL.
DbUp sorts embedded resource names; module folders are organization, not dependency ordering. Use dependency-safe batches when introducing cross-module migrations.
No live database migration is performed by this folder refactor.
