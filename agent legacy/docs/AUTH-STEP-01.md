# Auth tahap 1: input dan validasi

Prioritas diperbarui 10 November 2026: user memilih Commerce Foundation dahulu; kelanjutan login Platform Admin ditunda. Instruksi tahap berikutnya di bawah berlaku ketika pekerjaan Identity dilanjutkan, bukan sebagai tugas coding terdekat. Lihat [ADR 0004](adr/0004-commerce-first-priority.md).

Tahap belajar lokal, bukan login yang sudah berfungsi. Identity dan Commerce adalah modul dalam satu Seller.Api. Tidak ada akses SQL, akun, password hash, token, sesi atau role pada tahap ini. Endpoint sementara hanya dipetakan di Development; di Production route tidak dipetakan dan request anonymous mendapat 401 dari fallback authentication. Jangan deploy skeleton ini sebagai Identity provider.

## Menjalankan dan debug

- Jalankan `scripts\run.bat` dari root repo: API bersama memakai `http://localhost:5080`. Handler login tidak mengakses database, tetapi host bersama tetap memerlukan konfigurasi ConnectionStrings:Backend dan Authentication:Authority/Audience seperti README. User Secrets lama tetap digunakan.
- Untuk debug Visual Studio: buka `Seller.slnx`, pilih `Seller.Api` sebagai startup project, gunakan profil Seller.Api, lalu F5. Jangan menjalankan script dan F5 bersamaan pada port yang sama.
- Breakpoint pertama: `Modules/Identity/Features/Login/Endpoint.cs`, baris `var validation = ...` untuk melihat request hasil JSON binding.
- Step Into `Validator.cs` untuk aturan field; constructor validator berjalan ketika DI membuat validator sebelum endpoint dipanggil.
- Input invalid masuk cabang `Results.BadRequest`; handler tidak dipanggil.
- Input valid masuk `Handler.cs`, baris `return AppMessages.LoginNotImplemented`. Ini titik sambung tahap pengecekan akun nanti.
- Step berikutnya kembali ke Endpoint dan menghasilkan 501, sengaja bukan 200/401 karena kredensial belum diperiksa.
- Pakai kredensial dummy saat debug. Jangan log request atau password.

## Postman

- Method: `POST`.
- URL: `http://localhost:5080/api/v1/authentications`.
- Authorization: No Auth.
- Header: `Content-Type: application/json`.
- Body: raw JSON, `{"username":"debug-user","password":"dummy-password"}`.
- Hasil input valid: HTTP 501, `{"success":false,"message":"Input is valid. Account verification and token issuance are not implemented yet.","data":null,"errors":[],"traceId":"<generated>"}`.
- Coba username kosong: HTTP 400, `success:false`, `data:null`, `errors` berisi `code`, `field`, `message`.
- Batas tahap awal: username wajib maksimum 100 karakter, password wajib maksimum 256 karakter. Tidak ada aturan kompleksitas password login atau normalisasi password.
- Body JSON rusak: HTTP 400; Content-Type tidak sesuai: HTTP 415. Semua respons tersebut memakai envelope.

## Batas tahap dan berikutnya

- Login kini memakai middleware bersama: exception handler, CORS allowlist dan global rate limiter. Belum ada rate limit khusus percobaan login, akun atau token sendiri. Jangan gunakan kredensial asli atau expose tahap belajar ini ke traffic publik.
- Proteksi JWT/policy Commerce tetap dipertahankan dalam host yang sama. Token untuk Commerce belum dapat dibuat dari endpoint ini.
- Tahap berikutnya setelah flow ini dipahami: desain tabel akun dan stored procedure pencarian username, lalu sambungkan repository Dapper ke Handler. Hash verification dan token dikerjakan bertahap setelahnya.
