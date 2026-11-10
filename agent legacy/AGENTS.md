# Backend AI Instructions

## Project identity
This repository is the backend foundation for the new Seller migration project. PUVA is a technical reference only. Seller migration means moving seller-customer relationships to seller-owned channels, starting with WhatsApp and Commerce APIs. Follow docs/PRODUCT.md; do not assume an existing legacy Seller codebase.

Seller Hub complements marketplaces: acquisition can happen anywhere, while direct commerce and retention grow through seller-owned channels. Do not assume mass customer migration or build a new marketplace. Read docs/PRODUCT-VISION.md for the user-supplied business thesis, conceptual roadmap and validation hypotheses. AI is an interface to Commerce; the product must remain useful without AI. Prices, metrics, future channels and roadmap phases are not finalized contracts or authorization to implement everything. Follow docs/TODO.md for implementation status and unresolved sequencing decisions.

Current priority (user confirmed 10 November 2026): Commerce Foundation first; Platform Admin login work is deferred. Preserve existing Identity scaffolding and security boundaries. Specify seller/customer ownership and contracts before exposing business data. See docs/adr/0004-commerce-first-priority.md.

## Mulai bekerja
Baca docs/PRODUCT.md jika sudah dibuat; jika belum, gunakan docs/PRODUCT.template.md hanya sebagai daftar pertanyaan, bukan fakta bisnis. Baca docs/ARCHITECTURE.md dan docs/CODING-STANDARDS.md. Muat dokumen lain sesuai tugas.
Instruksi pengguna yang eksplisit mengungguli default starter. Catat perubahan keputusan yang berdampak di ADR. Jangan mengarang domain, schema, permissions, integrasi, atau hasil pengujian.

## Default teknik
.NET 10 Web API dengan Minimal APIs, Vertical Slice, pragmatic Clean dan DDD ringan. SQL Server melalui Dapper dan stored procedure saja. Handler langsung tanpa MediatR; jangan tambahkan EF Core.
CancellationToken untuk I/O. Endpoint lowercase dan plural. ApiResponse<T> konsisten. Komentar C# memakai /* ... */, bukan XML summary.
Gunakan FluentValidation untuk Request yang memiliki input. Ikuti modular monolith di docs/ARCHITECTURE.md dan docs/adr/0003-modular-monolith.md. Satu Seller.Api, modul Identity/Commerce di Modules/, satu Seller.Database; jangan buat project/service per modul. Pola slice PUVA tetap dipakai, bukan topologi microservice.

## Routing tugas
- Feature backend: .agents/backend.md dan .agents/skills/backend-feature/SKILL.md.
- Endpoint atau kontrak: docs/API-CONTRACT.md dan .agents/skills/api-endpoint/SKILL.md.
- Database: .agents/database.md dan .agents/skills/stored-procedure/SKILL.md.
- Pengujian: .agents/testing.md dan .agents/skills/integration-test/SKILL.md.
- Authentication, authorization, atau review keamanan: .agents/security.md dan docs/SECURITY.md.

File peran .agents/*.md adalah panduan yang dibaca atas arahan ini, bukan konfigurasi otomatis subagent. Jangan menjalankan delegasi hanya karena file peran tersedia.

## Workflow
Inspeksi pola dan perubahan lokal sebelum mengedit. Selesaikan perubahan yang diminta secara vertikal. Batasi refactor pada yang diperlukan. Update kontrak bila perilaku berubah.
Jalankan pemeriksaan yang sesuai dan laporkan yang lulus, gagal, atau tidak dapat dijalankan beserta alasannya. Jangan mengklaim starter ini sebagai API siap produksi.
Jangan commit secrets, data pelanggan, atau kredensial. Jangan mengubah database produksi atau deploy tanpa otorisasi pengguna.
