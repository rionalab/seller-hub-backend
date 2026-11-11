# Seller Hub Backend

Backend Seller Hub untuk direct commerce dan hubungan customer milik seller. Prioritas aktif adalah Commerce Foundation; login Platform Admin ditunda. Baca [Product](docs/PRODUCT.md), [Vision](docs/PRODUCT-VISION.md), [Business backlog](docs/BUSINESS-BACKLOG.md) dan [TODO](docs/TODO.md).

Panduan agent ada di [AGENTS.md](AGENTS.md). Proyek mengadopsi starter Controllers/UseCase dengan satu Seller.Api, Dapper/SP dan tool migrasi Seller.Database. Lihat [Architecture](docs/ARCHITECTURE.md) dan [hasil penyelarasan](docs/ALIGNMENT-REVIEW.md).

## Menjalankan fondasi

Mulai dari [panduan script untuk developer](scripts/README.md) untuk memilih perintah yang perlu dijalankan dan membedakannya dari script internal. Untuk koneksi dan migration, baca [panduan database](docs/DATABASE.md).

Gunakan SDK sesuai global.json. Konfigurasi Authentication:Authority (issuer HTTPS), Authentication:Audience dan ConnectionStrings:Backend melalui environment atau User Secrets API yang sudah ada. Jangan mengisi kredensial ke repository. Provider login belum dibuat; konfigurasi JWT bukan penerbitan token.

- scripts/build.bat: build solution.
- scripts/test.bat: pemeriksaan tooling dan test aplikasi.
- scripts/run.bat atau run-watch.bat: satu host API.
- scripts/generate-contract.bat: ekspor OpenAPI aktif melalui test, tanpa database.
- [Database setup](docs/DATABASE.md): migrasi manual pada target yang diotorisasi.

Kontrak aktif: GET /health (anonymous, tanpa akses DB) dan GET /openapi/v1.json hanya Development. Route login placeholder dan SystemChecks lama sudah diarsipkan. Belum ada endpoint bisnis; fallback authorization tetap berlaku.

Folder agent legacy/ menyimpan sejarah panduan/kontrak/kode dan tidak ikut solution. [ADR 0013](docs/adr/0013-seller-hub-starter-alignment.md) menjelaskan perubahan dan pengecualian migrasi historis. [Setup](docs/SETUP.md) tetap panduan bootstrap/adopsi; jangan scaffold ulang proyek ini.

## Sumber kebutuhan bersama

Checkout [seller-hub-specs](../seller-hub-specs/README.md) sejajar dengan backend dan frontend. AGENTS.md secara eksplisit merujuk kebutuhan bersama. Dokumen produk lokal hanya penunjuk; standar teknis, kontrak API dan hasil verifikasi tetap milik backend.
