# ADR 0003: Modular monolith

- Status: Accepted by user; supersedes the service/project topology in ADR 0002.
- Decision: one Seller.Api host containing Identity and Commerce modules, one Seller.Database migrator, one Seller.Api.Tests project.
- Reason: simpler local debugging, onboarding and deployment at the current project stage. Vertical Slice does not require microservices.
- Modules retain ownership and call explicit in-process contracts. No internal HTTP calls or cross-module database shortcuts.
- Shared contains cross-cutting infrastructure only. Future modules are added when implemented, not pre-scaffolded.
- Preserve existing JWT policies, route paths, secrets IDs, journal table and migration logical resource names.
- Local login URL moves from port 5081 to 5080. run-identity.bat is retained as a compatibility alias for run.bat, not another host.
- Identity remains input/validation only; no accounts, token issuance, role logic or new database objects are introduced.
- Existing credentials/settings are reused without reading or rewriting secrets. Live SQL/provider verification remains pending.
- Future WhatsApp/AI worker extraction is optional and requires a new decision; separate deployment is not the default.
