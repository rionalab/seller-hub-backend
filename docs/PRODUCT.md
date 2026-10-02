# Seller Commerce Platform

## Product direction
Help e-commerce sellers build direct customer relationships through their own WhatsApp, website and mobile channels. Marketplace channels support acquisition; the seller platform supports customer ownership and repeat purchases. This is a new commerce product, not a migration of the PUVA application or a confirmed legacy Seller codebase.

Source: the user-provided discussion "Rencana Migrasi Seller", https://chatgpt.com/share/6abf0fe6-c904-83ec-9c4a-7d8620142bf6, and the user's explicit instruction to start backend coding using PUVA's structure.

## Initial direction confirmed by the user
Start with WhatsApp and prepare backend APIs for products and orders. Bootstrap this backend using the existing PUVA structure. PUVA supplies technical conventions only.

## Planned scope from the discussion
- Products: search, details, variants and stock availability.
- Customers: customer identity and contact association.
- Carts: view, add, update and remove items.
- Orders: create, retrieve, status and cancellation.

The detailed operations are planning inputs, not implemented or fully specified contracts. The discussion proposed PendingPayment as an initial order status; the lifecycle, stock reservation, prices, currency, idempotency and cancellation rules still require feature specifications.

## Application boundaries
Commerce API owns commerce rules and data access. A separate WA/AI service handles webhooks, conversation state, model/tool calls and calls Commerce HTTP APIs. AI never receives direct SQL access.
Payment and shipping integrations, storefront/PWA, seller dashboard, mobile application, platform admin, marketplace synchronization and broader CRM are later scope. Do not scaffold all as deployable services.

## Current implementation
One Commerce API, separate Commerce database migrator, shared infrastructure and a SystemChecks example slice. Product/Customer/Cart/Order folders contain scope notes only; no business endpoint or schema is fabricated.

## Security and open decisions
Identity provider, seller/store tenancy, actor/customer binding, resource ownership, per-operation permissions and privacy retention must be specified before exposing business data.
backend.read protects the operational system-check endpoint only; it is not a commerce business permission.
The WhatsApp provider, LLM provider, actual catalog source and any data-import process remain undecided.
