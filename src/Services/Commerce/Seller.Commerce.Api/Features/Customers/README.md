# Customers

Planned feature: Customer identity and contact association for WhatsApp commerce.

Scope only; no business API or database schema is implemented yet.
Use the PUVA pattern: CustomersEndpoints.cs and operation folders containing Endpoint.cs, Handler.cs, Request.cs and Validator.cs when input exists. Register handlers in DependencyInjection/CustomersServiceCollectionExtensions.cs.
Before implementation, define seller/store ownership, permissions, request/response contract, invariants and stored procedures. See docs/PRODUCT.md and docs/API-CONTRACT.md from the repository root.
