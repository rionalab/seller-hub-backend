# API Contract

## Identity learning step 1 (Development only)

POST /api/v1/authentications in the shared Seller.Api on port 5080 accepts anonymous JSON username/password. Input validation only: 400 for missing/overlong input, 501 for valid input because account verification/token issuance are not implemented. No success token or session is issued. Route is absent outside Development; unauthenticated requests there receive 401 from fallback authorization. See [AUTH-STEP-01.md](AUTH-STEP-01.md) for Postman and debugging steps. Commerce authentication is unchanged.

## Routing
Gunakan /api/v1/{resources}, lowercase, plural nouns; identifier sebagai route segment.
GET membaca, POST membuat atau command bisnis, PUT mengganti, PATCH perubahan parsial bila kontraknya ditetapkan, DELETE menghapus.
Command bisnis boleh /api/v1/{resources}/{id}/approve jika memang tidak cocok dengan resource biasa. Jangan mengubah state melalui GET.

## Response standar
Target bentuk JSON ApiResponse<T>:
- success: boolean
- message: string
- data: T atau null
- errors: array objek { code, field, message }; kosong pada sukses
- traceId: string

Dokumentasikan nullability dan field wajib pada OpenAPI. Jangan mengembalikan HTTP 200 untuk kegagalan.
GET/PUT/PATCH: 200; POST create: 201 dan Location; DELETE: 204 tanpa body atau 200 dengan envelope bila memerlukan payload. Pilih satu pola per proyek.
400 input/business request tidak valid, 401 belum terautentikasi, 403 tidak diizinkan, 404 tidak ditemukan, 409 konflik, 429 throttled, 500 unexpected error dengan pesan aman.
Exception middleware memakai envelope yang sama. Jika framework menghasilkan ProblemDetails, konfigurasi jalur tersebut agar mengikuti keputusan kontrak; jangan mencampur tanpa dokumentasi.

## Pagination
Query page (mulai 1), pageSize (default 20, maksimum 100), search, sortBy, sortDirection.
Data: { items, page, pageSize, totalCount }. Reject nilai di luar batas. Allowlist sortBy dan asc/desc; jangan memasukkan nama kolom mentah ke SQL.
SP menerima offset/limit atau start/length yang dipetakan oleh repository.

## Kontrak feature
Saat endpoint pertama dibuat, catat method/path, autentikasi/policy, request, response, status, contoh serta aturan validasi. Template starter bukan daftar endpoint yang sudah berjalan.
OpenAPI harus mengikuti implementasi; regenerate client ketika kontrak berubah. Perubahan breaking memerlukan strategi kompatibilitas/versioning.

## Implemented base endpoints
- GET /health: anonymous liveness, no body or query parameters. 200 envelope with data { status: "healthy" }. Does not test dependencies.
- GET /api/v1/system-checks: Authorization: Bearer <access-token>, Accept: application/json, no body/query/path parameters. JWT must come from configured issuer/audience and contain backend.read in the space-delimited scope claim.
- 200: { "success": true, "message": "Request completed.", "data": { "status": "healthy", "checkedAtUtc": "2026-10-02T00:00:00Z" }, "errors": [], "traceId": "<request-trace>" }.
- Failure: data null, success false, safe message, errors [] and traceId. 401 invalid/missing token; 403 missing scope; 429 global request budget exhausted; 500 unexpected/database failure.
- Authenticated unknown routes return 404 envelope. Missing authentication on unrecognized routes is rejected by fallback authorization.
- GET /openapi/v1.json: development only, anonymous. The checked-in docs/openapi.json is generated from HTTP metadata. Authentication requirements are specified here and in the Postman collection; no automatic bearer security scheme is currently added to the generated document.
- Every request shares the process-wide 100/minute rate budget, including health/OpenAPI and development login; no queued requests.

Postman: import docs/postman/Seller.Commerce.postman_collection.json, set baseUrl and accessToken; body type is none. No content-type is required for these GET requests.
The stored procedure is src/Seller.Database/Scripts/Commerce/001_SystemChecks_Get.sql: CREATE PROCEDURE dbo.SystemChecks_Get, no parameters or table dependency, SET NOCOUNT ON, one result row. Example EXEC dbo.SystemChecks_Get.
These are foundation endpoints for the Seller migration project. Compatibility with existing Seller clients remains unverified until their contracts are supplied. Pagination and mutation conventions above apply to future features and are not implemented endpoints.
