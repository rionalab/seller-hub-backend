---
name: stored-procedure
description: Create, repair or optimize SQL Server stored procedures used by Dapper repositories, including paging and atomic writes. Use for SP, schema/query or repository-to-SP mapping tasks.
---

# stored-procedure

1. Baca AGENTS.md, .agents/database.md, bagian Penamaan dan perubahan database di docs/ARCHITECTURE.md, docs/SECURITY.md dan schema/SP/repository terkait.
2. Tetapkan parameter tipe/ukuran, nullability, output/result set, affected rows dan error semantics. Jangan menebak schema.
3. Siapkan perubahan sesuai aturan migrasi di docs/ARCHITECTURE.md, termasuk prasyarat, urutan dan status script yang sudah diterapkan. Gunakan CREATE OR ALTER bila target mendukungnya, SET NOCOUNT ON dan kolom eksplisit.
4. Periksa query dan dynamic SQL terhadap bagian SQL di docs/SECURITY.md.
5. Tentukan batas transaksi dan audit. Ikuti bagian Audit trail dan Batas transaksi di docs/ARCHITECTURE.md dan tanyakan detail cakupan/schema yang belum diputuskan sebelum implementasi terkait. Untuk transaksi di SP, gunakan TRY/CATCH, XACT_ABORT dan rollback sesuai ownership transaksi. Hindari merusak transaksi milik caller.
6. Sesuaikan Dapper mapping dan propagasi token mengikuti bagian Alur di docs/ARCHITECTURE.md.
7. Verifikasi pada database test terisolasi: sukses, konflik, paging dan atomicity sesuai perubahan. Untuk audit, uji commit data/audit bersama, kegagalan audit yang membatalkan perubahan bisnis, dan rollback transaksi luar bila digunakan. Gunakan data deterministik, cleanup serta parameter/result metadata.
8. Laporkan script, kebutuhan deploy, risiko kompatibilitas, rencana pemulihan kegagalan dan verifikasi yang tidak tersedia. Ikuti runner/riwayat migrasi yang sudah dipilih proyek; bila belum tersedia, laporkan prasyarat itu tanpa mengklaim script telah diterapkan. Jangan menjalankan perubahan live tanpa otorisasi.
