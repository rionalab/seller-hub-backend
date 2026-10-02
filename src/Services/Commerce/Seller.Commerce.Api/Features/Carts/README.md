# Carts

Planned feature: View a cart and add, update or remove its items.

Scope only; no business API or database schema is implemented yet.
Use the PUVA pattern: CartsEndpoints.cs and operation folders containing Endpoint.cs, Handler.cs, Request.cs and Validator.cs when input exists. Register handlers in DependencyInjection/CartsServiceCollectionExtensions.cs.
Before implementation, define seller/store ownership, permissions, request/response contract, invariants and stored procedures. See docs/PRODUCT.md and docs/API-CONTRACT.md from the repository root.
