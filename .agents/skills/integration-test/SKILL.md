---
name: integration-test
description: Add or run integration tests for ASP.NET HTTP pipelines and SQL Server repository/SP behavior. Use for real component boundaries, not isolated domain or UseCase unit tests. HTTP-only tests need a database only when persistence is part of the scenario.
---

# integration-test

1. Baca AGENTS.md, .agents/testing.md, docs/TESTING.md, kontrak serta implementasi yang ditargetkan.
2. Inspeksi framework/fixture test yang sudah dipakai; jangan install framework baru diam-diam.
3. Ikuti pemilihan boundary di docs/TESTING.md: WebApplicationFactory atau host test untuk HTTP, SQL Server terisolasi untuk repository/SP, atau keduanya jika alur gabungan diperlukan. HTTP dengan dependency pengganti hanya membuktikan boundary HTTP yang dipilih.
4. Pilih skenario pada bagian Test akses negatif sebagai kriteria selesai di docs/TESTING.md: belum login, policy tidak terpenuhi, ownership/tenant salah dan field sensitif sesuai perubahan. Sertakan akses yang diizinkan sebagai pembanding. Gunakan identity test yang jelas; jangan menonaktifkan authorization global agar test lulus. Bedakan handler authentication test dari verifikasi token nyata.
5. Hanya untuk skenario persistence/SP: siapkan schema/SP dan data fixture deterministik di SQL Server test terisolasi, dengan cleanup sesuai fixture proyek. Untuk HTTP-only tanpa persistence, lewati setup DB. Jangan gunakan kredensial atau database produksi.
6. Assert sesuai boundary: status/envelope/DTO untuk HTTP; mapping, persistensi dan rollback untuk DB. Untuk akses ditolak, periksa tidak ada data terlindungi yang bocor atau efek yang dilarang dalam boundary tersebut. Klaim scope repository/SP hanya dengan database test nyata, bukan mock UseCase.
7. Jalankan suite terarah, lalu checks wajib proyek. Jika dependency yang diperlukan tidak tersedia, tandai skenario terkait belum dijalankan dengan prasyaratnya; tetap jalankan pemeriksaan independen yang tersedia. Jangan menganggap skipped sebagai passed atau menuntut DB untuk HTTP-only yang tidak membutuhkannya.
8. Laporkan lokasi test, boundary, hasil run dan failure yang belum terselesaikan; jelaskan skenario akses yang tidak relevan atau belum terverifikasi sesuai docs/TESTING.md. Jangan menyatakan verifikasi akses selesai jika skenario relevan gagal atau belum dijalankan.
