---
name: backend-feature
description: Analyze, design and implement backend features in .NET APIs using Vertical Slice, direct UseCases and Dapper stored procedures. Use for planning or implementing new business operations or changes spanning validation, domain and persistence.
---

# backend-feature

Gunakan sebagai alur utama operasi bisnis menyeluruh. Muat spesialis hanya sesuai perubahan: kontrak/controller → api-endpoint; schema/SP atau mapping repository → stored-procedure; pemilihan test → .agents/testing.md, lalu integration-test bila boundary nyata diperlukan; keamanan → bagian relevan docs/SECURITY.md, dengan .agents/security.md hanya untuk review khusus/penelusuran temuan. Terapkan checklist spesialis dalam pekerjaan yang sama, jangan memulai ulang workflow atau kembali ke backend-feature dari spesialis. Tugas yang tidak mengubah endpoint atau persistence tidak perlu membuat komponen tersebut.

1. Ikuti prinsip Partner analisis dan perancangan fitur di AGENTS.md. Baca ../seller-hub-specs/docs/PRODUCT.md, docs/FEATURE-WORKFLOW.md dan spesifikasi fitur di specs (path saudara dari root repo), serta standar/ADR teknis lokal; inspeksi implementasi saat ini. Identifikasi sumber fakta, konflik dokumen/kode dan keputusan yang belum tersedia sebelum merancang solusi.
2. Susun analisis secukupnya sebelum implementasi:
   - Tujuan bisnis, target pengguna/aktor, masalah yang diselesaikan, hasil yang diharapkan dan batas scope.
   - Alur utama, aturan bisnis/invariant, status/transisi, input/output, ownership/permissions dan sumber data.
   - Kebutuhan yang mungkin terlewat sesuai dampak: kegagalan, pembatalan, duplikasi/concurrency, transaksi, audit, privasi, integrasi dan kebutuhan operasional.
   - Dampak kontrak dan arsitektur, alternatif yang masuk akal, rekomendasi beserta tradeoff, serta acceptance criteria yang dapat diuji untuk sukses/gagal/akses ditolak.
   Sampaikan ringkasan temuan penting dan pertanyaan yang benar-benar menghalangi keputusan. Tandai asumsi; jangan mengisinya sebagai fakta bisnis. Gunakan spesifikasi yang sudah disetujui tanpa mengulang seluruh diskusi. Untuk permintaan desain saja, hasilkan rancangan dan keputusan terbuka; untuk implementasi yang diotorisasi, lanjutkan setelah keputusan prasyarat tersedia.
3. Baca docs/API-CONTRACT.md dan .agents/backend.md. Cocokkan perubahan dengan tabel Routing pemeriksaan keamanan di docs/SECURITY.md dan baca persyaratan terkait, termasuk akses objek untuk feature biasa serta upload/integrasi bila terdampak. Tetapkan request/response dan error sebelum kode. Jika aturan akses produk belum diketahui dan menghalangi implementasi, tanyakan; jangan mengarang permissions atau membuat bypass.
4. Buat atau ubah operation di Features/{Feature}/{Operation}; gunakan validator yang sudah dipilih proyek, UseCase ExecuteAsync dan domain behavior bila dibutuhkan.
5. Bila persistence terdampak, ubah repository abstraction milik feature serta implementasi Infrastructure sesuai kebutuhan. Gunakan stored-procedure skill untuk schema/SP atau mapping yang berubah; teruskan token dan transaksi.
6. Bila endpoint/kontrak terdampak, gunakan api-endpoint skill untuk controller tipis, validasi, status/envelope, policy dan OpenAPI; jangan percaya actor/tenant dari client.
7. Update DI dan kontrak yang terdampak. Baca .agents/testing.md dan docs/TESTING.md untuk memilih unit/integration test dan skenario akses negatif sesuai risiko; jalankan build/test yang tersedia. Gunakan integration-test hanya untuk boundary yang dipilih. Jangan menyatakan verifikasi akses selesai sebelum skenario relevan lulus.
8. Perbarui spesifikasi/backlog dan status lintas BE/FE di ../seller-hub-specs/docs/ dengan keputusan yang sudah disepakati; kontrak API dan bukti teknis tetap di backend; gunakan ADR bila keputusan arsitektur berdampak. Laporkan file/perilaku yang berubah, verifikasi termasuk pemeriksaan keamanan yang relevan, dan batas yang belum dapat diperiksa. Sebutkan temuan atau prasyarat yang belum terselesaikan; gunakan .agents/security.md bila perlu penelusuran keamanan khusus. Jangan mengklaim test berjalan tanpa output.
