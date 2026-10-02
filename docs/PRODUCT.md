# PUVA Backend Base

## Purpose
Reusable backend foundation for PUVA-style projects, owned by rionalab. This repository contains technical infrastructure and one operational slice. It is not the PUVA business application.

## Scope
.NET 10 controller API, feature-based Vertical Slice with pragmatic Clean boundaries, SQL Server/Dapper stored procedures, separate DbUp migration executable, JWT authorization, centralized responses/messages, version-ready routes and executable HTTP tests.

## Consumers
Backend developers and future API clients. No frontend is included or modified. There are no existing consumers of this new contract.

## Data and permissions
The operational GET /api/v1/system-checks endpoint requires a trusted issuer JWT with the backend.read scope. This is a new technical scope for this base, not a copied PUVA business permission. Its stored procedure reads server UTC time; no customer or business tables are copied.
Business roles, tenancy, ownership, workflows, retention, audit requirements and actual identity provider remain to be specified per product.

## Acceptance
The solution builds; anonymous business requests receive 401; authenticated requests without scope receive 403; allowed requests use the documented envelope; failures hide internal details; persistence calls only a named stored procedure.
Live SQL Server and identity-provider validation are deployment prerequisites, separately tracked in SECURITY-REVIEW.md.
