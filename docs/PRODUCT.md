# Seller Migration Backend Base

## Purpose
Backend foundation for the new Seller migration project, owned by rionalab. PUVA is only a technical reference for backend patterns, not the product being built. This repository currently contains technical infrastructure and one operational slice.

The source Seller application's repository, stack, existing contracts/data model, migration phases and initial business features are not yet specified. Do not infer or copy PUVA business requirements. Preserve existing Seller behavior and contracts once the source system is supplied and inspected.

## Scope
.NET 10 controller API, feature-based Vertical Slice with pragmatic Clean boundaries, SQL Server/Dapper stored procedures, separate DbUp migration executable, JWT authorization, centralized responses/messages, version-ready routes and executable HTTP tests.

## Consumers
Backend developers and future API clients. No frontend is included or modified. There are no existing consumers of this new contract.

## Data and permissions
The operational GET /api/v1/system-checks endpoint requires a trusted issuer JWT with the backend.read scope. This is a new technical scope for this base, not an established Seller business permission. Its stored procedure reads server UTC time; no customer or business tables are copied.
Business roles, tenancy, ownership, workflows, retention, audit requirements and actual identity provider remain to be specified per product.

## Acceptance
The solution builds; anonymous business requests receive 401; authenticated requests without scope receive 403; allowed requests use the documented envelope; failures hide internal details; persistence calls only a named stored procedure.
Live SQL Server and identity-provider validation are deployment prerequisites, separately tracked in SECURITY-REVIEW.md.
