# Bootstrap verification

## Original bootstrap verification (historical)
The following results describe the original bootstrap, not a new dependency audit.

## Verified locally
- Build: Release, zero warnings/errors.
- Locked restore with NuGetAudit=true and NuGetAuditMode=all: passed without advisory warnings. The package-list audit with --vulnerable --include-transitive --no-restore also passed for all three projects with no known vulnerable packages reported by the configured sources. Its first attempt timed out; the retry completed.
- HTTP tests: 12 passed; real JWT bearer validation with test-only signing keys checks issuer, audience, lifetime, signature, missing authentication and missing scope.
- Success/error envelope, safe 500, 404, anonymous liveness, 429 and generated OpenAPI tested.
- SQL repository uses a fixed procedure name, CommandType.StoredProcedure, a 15-second timeout and propagated cancellation.
- No business records, production configuration or credentials copied from PUVA.
- Authentication deny-by-default; liveness, development OpenAPI and the development-only login placeholder are explicitly anonymous.
- JWT metadata requires HTTPS; startup requires issuer/audience/connection configuration.
- CORS defaults to no origins; no cookie auth; no credentials-enabled wildcard.
- Exception logs contain exception type and trace ID, not exception text, headers or payloads.

## Not verified / deployment gates
- SQL Server migration and Dapper result mapping against a live isolated SQL Server: NOT RUN (no test database supplied).
- Real identity provider discovery/signing-key rotation and issued tokens: NOT RUN (provider unspecified).
- Ownership/IDOR: NOT APPLICABLE to the current endpoint (no object ID); mandatory on future resource endpoints.
- Production TLS, trusted proxy configuration, database network access and EXECUTE-only runtime grants: deployment validation required.
- Load/distributed throttling: NOT RUN; current limiter is global per API process, 100 requests/minute, no queue.
- Business audit, tenancy and privacy retention: requirements pending.

This is a tested bootstrap, not production security certification. Tests replace persistence only; they do not disable JWT authentication.

## Modular monolith refactor
Verification: Release build succeeded with zero warnings/errors; 21 HTTP tests and 8 stubbed tooling scenarios passed; locked restore passed. OpenAPI regenerated and both module routes asserted. Reflection against the built migrator confirmed the exact legacy embedded SQL resource name. No live SQL migration, real issuer verification or new vulnerability audit was performed.
Identity and Commerce share the existing JWT, CORS, limiter and exception pipeline. Login remains Development-only input validation and cannot issue tokens. No authorization bypass is added to Commerce. Folder migration does not verify live SQL or issuer discovery. See ADR 0003 and AUTH-STEP-01.md.
