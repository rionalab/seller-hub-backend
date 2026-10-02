# ADR 0001: Backend foundation
Status: Accepted for this base by the bootstrap request.

## Evidence
Starter: rionalab/dotnet-backend-starter at 5d69fb6938a361ef602d600a99ec7e2cfc52fdc7.
PUVA reference: rionalab/puva-be local checkout at 9c2941cc017937090471531a7dc4e8900f590b1c.
Inspected PUVA AGENTS.md, Program.cs, Users/GetById/Handler.cs, package manifests and coding standards.

## Decision
This repository targets the new Seller migration project. PUVA provides technical patterns only; its domain, business permissions and service topology are not Seller requirements.
Retain the starter's controllers and single API assembly with feature-owned abstractions, direct UseCase calls and Infrastructure implementations. PUVA currently uses Minimal APIs and feature Handlers; copying its transport is unnecessary to retain its Vertical Slice principles.
Use .NET 10, SQL Server, Dapper parameterized stored procedures and a separate DbUp executable, following PUVA's database/deployment boundary.
Use explicit validation and MVC binding validation for this zero-input operational slice. Add FluentValidation when an actual input-bearing feature requires its rules; PUVA uses FluentValidation but this base does not install an unused dependency.
Use external OIDC/JWT bearer authentication with signature, issuer, audience and lifetime validation. Identity provider remains deployment configuration. No login/token issuance or authentication bypass is provided.
Use /api/v1 route segments; version negotiation and a versioning library are deferred until multiple versions need to coexist.
Do not activate microservices, messaging, gateway, cache or realtime infrastructure without a product requirement.

## Consequences
One assembly stays simple; folder boundaries need review. API startup requires explicit issuer, audience and connection configuration. DB migrations have separate credentials and execution. A global per-process request budget bounds limiter state; tune distributed/per-user protection at deployment.
