---
name: api-endpoint
description: Create or change ASP.NET controller endpoints, HTTP contracts, DTOs and API version compatibility. Use for endpoint-focused tasks; use backend-feature for complete business operations.
---

# api-endpoint

Untuk tugas endpoint saja, batasi pekerjaan pada kontrak dan implementasi yang diperlukan. Bila dipakai dari backend-feature, terapkan checklist ini tanpa menjalankan ulang alur feature. Jika perubahan memerlukan aturan bisnis yang belum ditentukan, identifikasi keputusan tersebut; jangan mengarang domain atau memperluas scope otomatis.

1. Baca AGENTS.md, docs/API-CONTRACT.md, docs/SECURITY.md dan controller terkait.
2. Tentukan method, resource, version, request/response DTO dan nullability sesuai docs/API-CONTRACT.md.
3. Tentukan authentication/policy, ownership, validation dan HTTP status untuk semua outcome.
4. Implementasikan controller tipis yang memanggil UseCase dan meneruskan CancellationToken.
5. Selaraskan response dan mapping validation/exception, termasuk framework errors, dengan bagian Response standar di docs/API-CONTRACT.md.
6. Dokumentasikan OpenAPI dan breaking changes; regenerate client hanya jika toolchain tersedia.
7. Pilih test melalui .agents/testing.md; gunakan integration-test bila binding, pipeline HTTP, status, response atau policy perlu diverifikasi. Jangan mewajibkan database bila boundary yang diuji tidak menyentuh persistence. Laporkan perubahan kontrak dan batas verifikasi.
