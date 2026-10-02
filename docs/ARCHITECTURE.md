# Architecture

## Default dan batas
Target .NET 10, Controllers, modular monolith awal, feature-based Vertical Slice. Runtime tersedia di src/Seller.Backend.Api; keputusan bootstrap ada di adr/0001-backend-foundation.md. Paket dipin melalui csproj dan packages.lock.json.
Pisahkan microservice hanya jika ada kebutuhan batas domain, ownership, scaling, atau deployment yang nyata. Jangan membuat layanan baru otomatis.

## Struktur kode saat implementasi
- src/Seller.Backend.Api/Features/{Feature}/{Operation}/: request, response, validator bila dipakai, UseCase.
- src/Seller.Backend.Api/Features/{Feature}/: controller, domain entities/value objects dan repository abstraction milik feature.
- src/Seller.Backend.Api/Infrastructure/: implementasi repository Dapper, connection factory, integrasi eksternal.
- src/Seller.Backend.Api/Common/: ApiResponse, AppMessages, exception handler dan utilitas lintas feature.
- database/: schema dan stored procedure berversi.
- tests/Seller.Backend.IntegrationTests/: HTTP/JWT tests; persistence diganti fixture, bukan bukti integrasi DB.

Mulai satu proyek API; folder tidak harus menjadi assembly. Domain tidak bergantung pada ASP.NET, Dapper, atau SQL client. UseCase bergantung pada abstraction repository; Infrastructure mengimplementasikannya. Controller memanggil UseCase; Program.cs menjadi composition root. Jangan memanggil satu controller dari controller lain.

## Alur
Controller → validation → UseCase → domain bila diperlukan → repository abstraction → Dapper/SP.
Gunakan domain behavior untuk invariant bisnis yang nyata; jangan membuat aggregate kosong untuk CRUD sederhana.
Gunakan ExecuteAsync pada UseCase. Tanpa MediatR dan EF Core. Dapper memakai parameter dan CommandType.StoredProcedure; token diteruskan melalui CommandDefinition.

## Keputusan terbuka
- Validator: validasi eksplisit/MVC dipilih untuk bootstrap; FluentValidation ditambahkan saat feature input memerlukannya.
- Authentication: external OIDC/JWT bearer; provider konkret harus dikonfigurasi. Lihat ADR 0001.
- API versioning: konvensi /api/v1 siap; library dan kebijakan migrasi dipilih saat dibutuhkan.
- Logging terstruktur dan OpenAPI tersedia. Audit table, SignalR, caching dan client generation menunggu kebutuhan produk.
- Paket dan SDK: verifikasi kompatibilitas serta pin versi saat implementasi runtime.

## Transaksi dan performa
Tentukan batas transaksi per UseCase, gunakan connection/transaction yang sama untuk operasi atomik. Simpan audit perubahan atomik bila dibutuhkan. Hindari repository yang membuka transaksi terpisah untuk tiap langkah.
Pagination server-side dengan batas ukuran; hindari mengambil BLOB pada list. Pilih kolom eksplisit. Jangan cache data privat tanpa scope dan invalidation yang jelas.
