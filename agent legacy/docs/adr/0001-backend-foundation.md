# ADR 0001: Initial backend foundation
Status: Partially superseded by ADR 0002.

## Sources
Starter: rionalab/dotnet-backend-starter at 5d69fb6938a361ef602d600a99ec7e2cfc52fdc7.
PUVA reference: rionalab/puva-be local checkout at 9c2941cc017937090471531a7dc4e8900f590b1c.

## Retained decisions
.NET 10, SQL Server, Dapper stored procedures, separate DbUp migrations, external OIDC/JWT bearer, centralized responses/messages, /api/v1 routes and repository-owned guidance.
No business data or domain from PUVA is imported.

## Superseded decisions
The first bootstrap used the starter's controller/UseCase and flat project layout. The user clarified that this is the Seller commerce project and explicitly requested PUVA's existing structure. ADR 0002 adopts service folders, Minimal API Endpoint/Handler slices, Shared and DependencyInjection.

## Superseded topology
Service/project layout and required separate WA/AI deployment are superseded by [ADR 0003](0003-modular-monolith.md). Retain this document as decision history, not current folder instructions.
