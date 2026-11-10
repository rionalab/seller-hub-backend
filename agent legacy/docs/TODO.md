# TODO & Status Seller Hub

Checklist dari fondasi proyek sampai implementasi produk. Status berdasarkan inspeksi checkout lokal pada 2 Oktober 2026; bukan status deployment atau isi GitHub.

## Penggabungan visi produk — 10 November 2026

Visi user digabungkan ke [PRODUCT.md](PRODUCT.md), dengan detail lengkap di [PRODUCT-VISION.md](PRODUCT-VISION.md). Pembaruan ini adalah dokumentasi, bukan verifikasi ulang implementasi atau deployment.

- [x] Catat positioning: melengkapi marketplace, membangun hubungan customer, direct commerce dan retention; tidak mengandalkan migrasi massal customer.
- [x] Catat target awal: existing customers + repeat purchases + existing WhatsApp interactions.
- [x] Catat roadmap konseptual: Commerce → WhatsApp → AI → Payment → Shipping → Seller Operations → CRM/Retention → Storefront → Marketplace Integration → Mobile bersyarat product-market fit.
- [x] **Keputusan user, 10 November 2026:** dahulukan Commerce Foundation; pekerjaan login Platform Admin ditunda. Scaffolding Identity tetap tersedia. Lihat [ADR 0004](adr/0004-commerce-first-priority.md).
- [ ] **Perlu spesifikasi:** konteks Seller dan tenant sebagai bagian Commerce Foundation; model seller/store dan membership belum diputuskan.
- [ ] **Perlu spesifikasi:** bagaimana transaksi dasar dicatat dan dipenuhi sebelum integrasi Payment/Shipping tersedia.
- [ ] **Validasi bisnis:** wawancara sekitar 10 seller dan cari 2–3 pilot; catat proses WhatsApp, repeat purchase, pain operasional, biaya marketplace dan willingness to pay.
- [ ] **Hipotesis harga:** validasi subscription Starter Rp99.000–149.000/bulan dan Growth Rp299.000–499.000/bulan serta biaya usage; belum menjadi paket atau kontrak billing.
- [ ] **Metrik:** definisikan repeat GMV melalui kanal seller sebagai kandidat north star, beserta conversion, repeat order, retention, waktu operasional yang dihemat dan handover; belum ada baseline/target tervalidasi.
- [ ] **Rencana jangka panjang:** rincikan customer relationship history, CRM, dashboard seller dan storefront hanya ketika tahapnya diperlukan; mobile multi-seller masih opsi bersyarat, bukan keputusan implementasi.

AI adalah interface Commerce; produk harus tetap bernilai tanpa AI. Tracking menunggu kemampuan shipping. Pengalaman WhatsApp tanpa registrasi customer terpisah tidak menghapus kebutuhan binding identitas dan otorisasi. Seluruh daftar ini bukan instruksi untuk mengimplementasikan semua fitur sekaligus.

## Cara membaca dan memperbarui

- [x] Selesai untuk aktivitas yang tertulis: file/implementasi tersedia atau keputusan sudah dinyatakan pengguna.
- [ ] Belum selesai. Label **Belum mulai**, **Perlu keputusan**, atau **Belum diverifikasi** menjelaskan kondisinya.
- Folder kosong/catatan scope bukan implementasi fitur. Kode tersedia bukan bukti berhasil pada SQL Server/provider asli.
- Tandai task implementasi selesai setelah contract, kode, dokumentasi dan pengujian yang relevan diperiksa. Catat verification gap terpisah.
- User ikut menulis kode Identity; assistant membantu desain, langkah kecil dan review. Checklist ini tidak mengotorisasi implementasi seluruh fitur sekaligus.
- Semua perubahan lokal dahulu. Tidak commit/push tanpa permintaan user.

## Keputusan struktur terbaru

Modular monolith: satu Seller.Api, Identity dan Commerce sebagai modul, satu Seller.Database dan satu Seller.Api.Tests. ADR 0003 menggantikan topologi service sebelumnya. Auth tetap bertahap, belum ada token/akun baru.

## Ringkasan

| Tahap | Status |
| --- | --- |
| Panduan AI untuk pengembangan | Tersedia |
| Scaffolding dan struktur Commerce | Tersedia |
| Setup database lokal | Tool tersedia; SQL Server asli belum diverifikasi |
| Baseline API/security | Tersedia; belum sertifikasi production |
| Identity provider sendiri | Dipilih; modul input/validasi tersedia, verifikasi akun/token belum dibuat |
| Login, sesi, role/permission bisnis | Belum mulai |
| Products, Customers, Carts, Orders | Folder scope tersedia; implementasi belum mulai |
| WhatsApp dan AI runtime | Belum mulai |
| Platform Admin | Daftar fitur kasar; implementasi belum mulai |
| Production deployment | Belum mulai |

## 1. Setup AI untuk pengembangan

Bagian ini adalah panduan coding untuk AI assistant, bukan AI yang membalas WhatsApp.

- [x] Adopsi starter rionalab/dotnet-backend-starter.
- [x] AGENTS.md: konteks proyek, stack dan routing instruksi.
- [x] Panduan peran backend, database, security dan testing di .agents/.
- [x] Skill repository backend-feature, api-endpoint, stored-procedure dan integration-test di .agents/skills/.
- [x] PRODUCT.md, ARCHITECTURE.md, CODING-STANDARDS.md, API-CONTRACT.md dan SECURITY.md.
- [x] Template ADR dan catatan keputusan struktur backend.
- [x] Identitas Seller Hub; PUVA dipakai sebagai referensi teknis saja.
- [x] Sepakati pola kerja Identity: user coding, assistant membantu desain/review; perubahan lokal dahulu.

## 2. Scaffolding proyek

- [x] Repo backend terpisah dan solution Seller.slnx.
- [x] SDK .NET 10, nullable references, package version dan lock files.
- [x] Project Seller.Api (satu host untuk seluruh modul).
- [x] Project Seller.Database terpisah dari startup API.
- [x] Project Seller.Api.Tests.
- [x] .gitignore untuk build output dan konfigurasi lokal.
- [x] Seluruh entry point .bat dikumpulkan di scripts/.
- [x] scripts/build.bat, test.bat, run.bat, run-watch.bat dan generate-contract.bat.

## 3. Struktur mengikuti PUVA

- [x] src/Seller.Api/Modules/Commerce/ dan tests/Seller.Api.Tests/Modules/Commerce/.
- [x] Minimal API dengan feature group dan operation Endpoint.cs + Handler.cs.
- [x] DependencyInjection untuk registrasi service dan feature.
- [x] Shared/Responses, Exceptions, Database, Configuration dan Validation.
- [x] SQL Server melalui Dapper dan stored procedure; CancellationToken diteruskan.
- [x] FluentValidation terdaftar; Request/Validator ditambahkan hanya ketika operasi punya input.
- [x] Contoh slice SystemChecks lengkap: endpoint, handler, persistence dan SP.
- [x] Folder scope Products, Customers, Carts dan Orders.
- [ ] **Belum mulai:** implementasi bisnis pada keempat folder tersebut; saat ini masing-masing berisi README scope.

## 4. Setup dan migrasi database

- [x] DbUp dengan script bernomor, transaction per script dan journal dbo.SellerBackendSchemaVersions.
- [x] Migrasi 001_SystemChecks_Get.sql tersedia.
- [x] scripts/setup-db.bat dan database.ps1: wizard SQL lokal dengan Windows Authentication.
- [x] Input server/nama database, pilihan sertifikat lokal dan pembuatan database jika belum ada.
- [x] Simpan koneksi API dan migrator di User Secrets setelah migrasi sukses.
- [x] scripts/deploy-db.bat memakai koneksi tersimpan atau override environment.
- [x] Panduan onboarding/troubleshooting di DATABASE.md.
- [x] Delapan skenario pengujian script lulus pada verifikasi sebelumnya di checkout ini; SQL dan penyimpanan secret memakai stub.
- [ ] **Belum diverifikasi:** setup, CREATE DATABASE, migrasi ulang dan mapping Dapper pada SQL Server test asli.
- [ ] **Belum mulai:** schema/SP bisnis; SP yang tersedia baru SystemChecks.
- [ ] **Belum diverifikasi:** akun runtime dengan hak EXECUTE terpisah dari akun deployment untuk environment bersama.

## 5. Baseline API dan security yang sudah tersedia

- [x] Route lowercase/plural dengan prefix /api/v1.
- [x] ApiResponse, AppMessages, exception handler dan error response terpusat.
- [x] Validasi konfigurasi wajib saat startup.
- [x] Validasi JWT issuer, audience, lifetime dan signature pada Commerce.
- [x] Deny-by-default authorization dan policy teknis backend.read.
- [x] CORS allowlist, global rate limit dan pengaturan transport/security headers dasar.
- [x] Anonymous liveness /health dan OpenAPI development.
- [x] OpenAPI dan koleksi Postman untuk endpoint yang tersedia.
- [x] Dua belas tes HTTP/JWT lulus pada verifikasi sebelumnya; persistence memakai stub.
- [ ] **Belum diverifikasi:** issuer asli, discovery dan rotasi signing key.
- [ ] **Belum mulai:** role/permission bisnis, ownership dan isolasi data antar-seller.

Commerce saat ini hanya memvalidasi token dari Authority yang dikonfigurasi. Ini bukan implementasi login atau penerbitan token.

## 6. Rancangan Identity/Auth — ditunda setelah prioritas Commerce

- [x] User memilih membangun Identity provider sendiri.
- [x] Scope coding awal disepakati: login Platform Admin; bukan registrasi publik admin.
- [ ] **Perlu keputusan:** pisahkan admin platform, anggota seller, customer dan aplikasi layanan dalam model identitas.
- [ ] **Perlu keputusan:** hubungan seller/store, membership dan apakah satu seller memiliki banyak store.
- [ ] **Perlu keputusan:** komponen hashing/password dan penerbitan/validasi token standar yang dipakai.
- [ ] **Perlu keputusan:** kontrak login, refresh, logout, me, forgot-password dan reset-password.
- [ ] **Perlu keputusan:** umur token, penyimpanan token di browser, transport sesi serta proteksi yang sesuai.
- [ ] **Perlu keputusan:** bootstrap admin pertama, MFA dan pemulihan akses.
- [ ] **Perlu keputusan:** suspension/perubahan permission, pencabutan sesi dan access token yang masih berlaku.
- [ ] Dokumentasikan keputusan Identity di ADR dan API-CONTRACT sebelum implementasi.

Daftar endpoint pada diskusi masih rancangan, belum kontrak final atau API yang berjalan.

## 7. Scaffolding Identity

Update bertahap: modul `Identity` dan test project sudah dibuat untuk input/validasi login lokal saja. Lihat [AUTH-STEP-01.md](AUTH-STEP-01.md). Endpoint Development mengembalikan 400 atau 501; belum mengautentikasi akun. Daftar tahap lengkap di bawah belum seluruhnya selesai.

- [x] Scaffold awal src/Seller.Api/Modules/Identity (Development-only input/validation).
- [ ] **Belum mulai:** migrasi akun Identity di src/Seller.Database/Scripts/Identity (bukan project terpisah).
- [x] Tes modul Identity pada Seller.Api.Tests dan registrasi project dalam solution untuk tahap input/validation.
- [ ] Struktur Features/Authentication, Sessions, Users, Shared dan DependencyInjection.
- [ ] Tambah schema/SP Identity melalui migrator bersama Seller.Database.
- [ ] Pengelolaan signing key di luar repo, public-key publication/discovery sesuai protokol yang dipilih, serta rencana rotasi key.

## 8. Akun, role dan permission

- [ ] Rancang tabel akun, role, permission dan relasinya.
- [ ] Rancang seller/store membership setelah model tenancy diputuskan.
- [ ] Buat migrasi dan stored procedure Identity.
- [ ] Implementasikan hashing dan verifikasi password menggunakan komponen teruji.
- [ ] Bootstrap admin pertama tanpa kredensial bawaan.
- [ ] Audit perubahan akun, role, permission dan status akses.

## 9. Login dan profil admin

- [ ] Validasi request login serta status akun.
- [ ] Pembatasan percobaan login dan respons yang tidak membocorkan keberadaan akun.
- [ ] Penerbitan access token dengan claim yang dibutuhkan, issuer, audience dan expiry.
- [ ] Endpoint profil dan permission pengguna saat ini.
- [ ] Tes sukses, kredensial salah, akun nonaktif, input invalid dan throttling.

## 10. Sesi, recovery dan MFA

- [ ] Simpan hash refresh token dan metadata sesi.
- [ ] Refresh-token rotation dan penanganan reuse secara atomik.
- [ ] Logout sesi saat ini dan seluruh sesi.
- [ ] Terapkan aturan reset password/suspension terhadap sesi aktif.
- [ ] Forgot/reset password dengan respons aman dan token sekali pakai.
- [ ] MFA admin dan recovery sebelum production.
- [ ] Tes expiry, reuse, concurrent refresh, pencabutan dan recovery.

## 11. Integrasi Identity ke Commerce

- [ ] Konfigurasikan Commerce untuk memvalidasi token provider Identity milik kita.
- [ ] Tentukan serta terapkan permission bisnis per operasi.
- [ ] Validasi seller/store membership dan resource ownership di backend.
- [ ] Tes 401, 403, akses lintas seller/customer, issuer/audience salah dan key rotation.
- [ ] Perbarui contract, contoh Postman dan dokumentasi onboarding.

## 12. Fondasi bisnis Commerce

- [ ] Tetapkan kontrak, schema/SP, aturan tenant dan acceptance criteria tiap feature sebelum coding.
- [ ] Products: pencarian, detail, varian dan ketersediaan stok.
- [ ] Customers: identitas serta pemetaan kontak dalam konteks seller.
- [ ] Carts: lihat, tambah, ubah dan hapus item.
- [ ] Orders: buat, lihat, status dan pembatalan.
- [ ] Putuskan harga/currency, reservasi stok, idempotency dan lifecycle order; PendingPayment baru usulan awal.
- [ ] Uji isolasi seller/customer dan konsistensi transaksi pada SQL Server test asli.

## 13. Auth integrasi eksternal (opsional, bukan syarat antarmodul)

Ditunda sampai ada client/service eksternal yang nyata. Komunikasi antarmodul dalam monolith tidak memerlukan client credentials.

- [ ] Daftarkan WA Service sebagai aplikasi layanan, terpisah dari akun admin.
- [ ] Implementasikan alur client credentials memakai komponen/protokol standar.
- [ ] Scope/audience minimum serta batas akses seller bagi token layanan.
- [ ] Rotasi dan pencabutan kredensial layanan.
- [ ] Tetapkan bagaimana konteks seller/customer diteruskan dan diverifikasi; token layanan tidak otomatis memberi akses semua customer.
- [ ] Tes kredensial salah/dicabut, scope salah, dan pemalsuan konteks seller/customer.

## 14. Integrasi WhatsApp

- [ ] **Perlu keputusan:** provider WhatsApp; penjelasan sebelumnya mengasumsikan Cloud API resmi Meta.
- [ ] Buat modul WhatsApp dalam aplikasi; worker terpisah hanya bila ada kebutuhan dan keputusan baru.
- [ ] Simpan kredensial provider di secret storage.
- [ ] Verifikasi awal webhook serta autentisitas setiap delivery sesuai provider.
- [ ] Mapping nomor bisnis penerima ke seller/store terdaftar.
- [ ] Mapping pengirim ke customer dalam konteks seller.
- [ ] Deduplication/idempotency webhook dan pengelolaan retry.
- [ ] Panggil kontrak aplikasi Commerce in-process dengan konteks seller/customer tervalidasi; jangan membuka database ke AI.
- [ ] Pengiriman balasan WhatsApp dan penanganan kegagalan.
- [ ] Tes end-to-end dengan akun/provider test.

## 15. AI runtime untuk WhatsApp

- [ ] **Perlu keputusan:** model/provider LLM dan kebijakan penyimpanan percakapan.
- [ ] Conversation context dan tool calling melalui kontrak aplikasi Commerce.
- [ ] Allowlist tool serta validasi argument; akses tidak ditentukan oleh instruksi pengguna/LLM.
- [ ] Harga, stok, customer dan status order berasal dari backend yang berwenang.
- [ ] Konfirmasi aksi transaksi, batas biaya/pemakaian dan human handover.
- [ ] Evaluasi jawaban, prompt injection, akses lintas seller dan kegagalan layanan.

## 16. Platform Admin — backlog kasar, belum implementasi

Daftar ini adalah cakupan produk awal untuk dirinci, bukan janji semua masuk MVP atau satu microservice per menu.

- [ ] Seller Management: registration, verification, activation, suspension dan profile.
- [ ] Subscription: plans, billing, invoice dan usage.
- [ ] Platform Monitoring: stores, orders, transactions dan system health operasional.
- [ ] AI Management: usage, token/cost, model configuration dan safety.
- [ ] Integration Management: WhatsApp, payment gateway, shipping dan marketplace.
- [ ] Support: tickets dan seller issues.
- [ ] Analytics: active sellers, GMV, MRR, churn dan AI usage; definisi metrik belum ditetapkan.
- [ ] Pertimbangkan usulan tambahan: audit, akses admin, quota/entitlements dan kebijakan data/privacy.

Liveness /health yang sudah tersedia belum memenuhi seluruh Platform Monitoring.

## 17. Kesiapan delivery/production

- [ ] Sinkronisasi OpenAPI/Postman setiap endpoint bertambah atau berubah.
- [ ] SQL integration tests, migrasi dan verifikasi least-privilege.
- [ ] Review secret/log redaction, authorization dan boundary data untuk fitur nyata.
- [ ] Konfigurasi TLS/proxy, key rotation, distributed throttling sesuai deployment.
- [ ] Recovery/backup, pemantauan, alert dan prosedur operasi.
- [ ] CI/CD dan deployment setelah diminta/disepakati; belum dibuat.

## Langkah terdekat

Dahulukan Commerce Foundation (tahap 12), sesuai konfirmasi user 10 November 2026. Mulai dengan konteks Seller, batas seller/store dan customer, kontrak serta acceptance criteria fitur Commerce pertama sebelum schema/SP dan implementasi vertikal. Urutan detail Products, Customers, Carts dan Orders belum diputuskan. Login Platform Admin dan kelanjutan Identity ditunda; scaffold yang ada dipertahankan. Penundaan login bukan izin menghilangkan authorization atau mengekspos data bisnis sebelum tenant/ownership dan akses yang diperlukan ditetapkan. Jangan menandai provider selesai hanya karena Commerce sudah bisa memvalidasi JWT.

Referensi: [Product](PRODUCT.md), [Architecture](ARCHITECTURE.md), [API contract](API-CONTRACT.md), [Database setup](DATABASE.md), [Verification gaps](SECURITY-REVIEW.md).
