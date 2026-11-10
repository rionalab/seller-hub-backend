# ADR 0002: Seller Commerce using the PUVA structure
Status: Accepted by the user's explicit clarification.

## Context
Seller migration means helping marketplace sellers develop their own customer channels, starting with WhatsApp and product/order APIs. It is not a PUVA implementation or an identified legacy software rewrite.
The user asked to imitate the structure already present in PUVA, not merely its general principles.

## Decision
Use src/Services/Commerce/Seller.Commerce.Api and Seller.Commerce.Database with matching tests/Services/Commerce/Seller.Commerce.Api.Tests.
Follow PUVA's Minimal API endpoint groups, operation Endpoint/Handler, Shared infrastructure, service/feature DependencyInjection and separate service-owned migration executable.
Use Request/Validator only for operations that have input. Register FluentValidation as PUVA does. Preserve the already-tested JWT/authorization/error baseline; the technical example keeps a feature-owned repository seam.
Keep Products, Customers, Carts and Orders as planned feature folders in Commerce. They do not yet expose routes or database objects.
Keep WA webhooks/AI conversations/tool calling in a separate future service. Only Commerce can access its database.
Starter guidance and skills are adapted to these decisions.

## Consequences
The first bootstrap's Controllers/UseCase and flat paths are superseded. HTTP SystemChecks behavior and route stay unchanged; project paths and namespaces change.
Consumers must follow the documented API contract, not private folder structure.
Business schemas, tenancy, authorization and order invariants remain feature design work, not guessed boilerplate.

## Superseded topology
Service/project layout and required separate WA/AI deployment are superseded by [ADR 0003](0003-modular-monolith.md). Retain this document as decision history, not current folder instructions.
