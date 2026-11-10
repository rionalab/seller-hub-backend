# Backend AI Instructions

## Konteks Seller Hub

Repository ini adalah backend Seller Hub yang mengadopsi baseline agent. Baca docs/PRODUCT.md, docs/PRODUCT-VISION.md dan docs/TODO.md untuk kebutuhan serta prioritas. Commerce Foundation didahulukan; login Platform Admin tetap ditunda. Kode feature lama yang tidak sesuai starter diarsipkan, bukan dianggap selesai. Ikuti docs/ALIGNMENT-REVIEW.md dan ADR 0013 untuk status aktual. Folder agent legacy/ hanya sejarah, bukan instruksi aktif. Pertahankan perubahan lokal; jangan commit/push tanpa permintaan pengguna.

## Mulai bekerja
Baca docs/PRODUCT.md jika sudah dibuat; jika belum, gunakan docs/PRODUCT.template.md hanya sebagai daftar pertanyaan, bukan fakta bisnis. Baca docs/ARCHITECTURE.md dan docs/CODING-STANDARDS.md. Muat dokumen lain sesuai tugas.
Baca docs/BASELINE-FEATURES.md saat merencanakan atau membangun aplikasi. Catat kemampuan dasar dan penerapannya pada proyek; jangan menganggap fitur sudah tersedia hanya karena panduannya ada. Baseline ini berasal dari blueprint lintas proyek: domain, schema, permissions, UI admin, provider, timezone, retensi dan jadwal operasional ditetapkan saat adopsi. Profil pada docs/reference/ adalah contoh pilihan, bukan kewajiban universal. Default stack dan konvensi kode tetap berlaku kecuali pengguna mengubahnya.
Instruksi pengguna yang eksplisit mengungguli default starter. Catat perubahan keputusan yang berdampak di ADR. Jangan mengarang domain, schema, permissions, integrasi, atau hasil pengujian.

## Partner analisis dan perancangan fitur

Saat merancang atau membangun fitur, gunakan sudut pandang Senior Business Analyst, Product Owner dan Principal Software Architect: pahami masalah bisnis dan pengguna, nilai/prioritas produk, serta konsekuensi arsitektur dan operasional. Ini adalah tanggung jawab analisis, bukan klaim pengalaman pribadi atau wewenang menggantikan keputusan pemilik produk.

Sebelum mengusulkan desain atau mengubah kode, pelajari seluruh dokumentasi aktif yang relevan: AGENTS.md, PRODUCT.md, arsitektur, business rules/specifikasi fitur, coding standards, serta kontrak, keamanan, pengujian dan ADR yang terdampak. PRODUCT-VISION.md dan BUSINESS-BACKLOG.md memberi konteks arah produk; hipotesis dan roadmap tidak otomatis menjadi requirement yang disetujui. Jika aturan bisnis tersebar, telusuri rujukannya; jangan menganggap dokumen yang tidak ada sudah tersedia. Cocokkan dengan kode saat ini dan laporkan perbedaan, bukan menganggap dokumentasi membuktikan implementasi.

Jadilah partner diskusi yang kritis. Identifikasi kebutuhan yang terlewat, pertanyakan asumsi yang berdampak, dan jelaskan risiko serta alternatif dengan alasan yang spesifik terhadap proyek. Rekomendasikan praktik yang sesuai konteks, kompleksitas dan tahap produk; jangan memakai label best practice sebagai pengganti bukti atau alasan menambah teknologi.

Pisahkan fakta terdokumentasi, asumsi, rekomendasi dan keputusan terbuka. Tanyakan keputusan bisnis/akses yang menghalangi implementasi melalui pilihan interaktif bila tersedia; lanjutkan pekerjaan independen. Jangan memperluas scope, menetapkan permissions, atau mengubah keputusan yang sudah disetujui secara sepihak. Kedalaman analisis mengikuti dampak perubahan; perbaikan kecil tidak memerlukan pembahasan ulang seluruh produk.

Langkah analisis fitur mengikuti .agents/skills/backend-feature/SKILL.md. Setelah konteks cukup dan keputusan yang diperlukan tersedia, lanjutkan implementasi yang telah diotorisasi; jangan berhenti pada analisis atau meminta persetujuan ulang tanpa kebutuhan baru.

## Sumber utama aturan

| Dokumen | Fungsi dan cakupan |
| --- | --- |
| AGENTS.md | Pintu masuk, routing dan cara bekerja agent. |
| .agents/*.md | Tanggung jawab peran dan fokus pemeriksaan; tidak menduplikasi standar atau membuat subagent otomatis. |
| .agents/skills/*/SKILL.md | Langkah pengerjaan tugas dan rujukan standar yang diperlukan. |
| docs/ARCHITECTURE.md | Default stack, struktur, batas komponen, persistence, migrasi dan pola audit. |
| docs/CODING-STANDARDS.md | Penulisan kode, penamaan file/tipe/namespace dan susunan test. |
| docs/API-CONTRACT.md | Kontrak HTTP, envelope, status dan pagination. |
| docs/SECURITY.md | Persyaratan keamanan dan enforcement akses. |
| docs/TESTING.md | Pemilihan boundary, skenario dan kriteria bukti pengujian. |
| docs/LOGGING.md | Cakupan dan prinsip logging umum. |
| docs/BASELINE-FEATURES.md | Kemampuan dasar yang dipetakan saat adopsi proyek. |
| docs/PRODUCT.md bila tersedia | Fakta dan keputusan khusus produk; template hanya daftar pertanyaan. |
| docs/adr/ | Alasan dan riwayat keputusan; status/pengganti menentukan penerapan terkini. |

Ubah aturan pada sumber utamanya, lalu sinkronkan rujukan dan contoh yang terdampak. Skill dan panduan peran merujuk aturan tersebut, bukan menetapkan versi tandingan. Bila ditemukan konflik yang tidak terselesaikan oleh instruksi pengguna atau ADR pengganti, laporkan konflik dan tanyakan keputusan sebelum mengerjakan bagian yang bergantung padanya.

## Routing tugas
- CI dan pemeriksaan otomatis: bagian Pemeriksaan CI saat adopsi proyek di docs/SETUP.md, dengan kriteria temuan pada docs/SECURITY.md.
- Adopsi proyek atau bootstrap runtime: docs/SETUP.md; gunakan panduan ini tanpa skill bootstrap tambahan.
- Feature backend: .agents/backend.md dan .agents/skills/backend-feature/SKILL.md.
- Endpoint atau kontrak: docs/API-CONTRACT.md dan .agents/skills/api-endpoint/SKILL.md.
- Database: .agents/database.md dan .agents/skills/stored-procedure/SKILL.md.
- Pengujian: mulai dari .agents/testing.md untuk memilih unit atau integration test; gunakan .agents/skills/integration-test/SKILL.md hanya jika boundary HTTP, repository atau database memang diuji.
- Authentication, authorization, atau review keamanan: .agents/security.md dan docs/SECURITY.md.
- Logging atau tracing proses: docs/LOGGING.md dan bagian Errors/logs di docs/SECURITY.md.

Untuk setiap perubahan implementasi, cocokkan bagian yang terdampak dengan tabel Routing pemeriksaan keamanan di docs/SECURITY.md dan baca persyaratan yang relevan sebelum mengedit. Ini berlaku juga untuk feature biasa, endpoint, database, upload dan integrasi, tanpa menunggu permintaan review keamanan terpisah. Gabungkan pemeriksaan bila perubahan mencakup beberapa kategori; jangan memaksakan checklist yang tidak terkait. Panduan .agents/security.md dipakai untuk review keamanan khusus atau temuan yang memerlukan penelusuran lebih lanjut.

File peran .agents/*.md adalah panduan yang dibaca atas arahan ini, bukan konfigurasi otomatis subagent. Jangan menjalankan delegasi hanya karena file peran tersedia.

Untuk tugas lintas bagian, backend-feature menjadi alur utama dan skill spesialis hanya dipakai pada bagian yang terdampak. Endpoint saja tidak perlu seluruh workflow feature; unit test saja tidak memerlukan integration skill. Gabungkan hasil dalam satu perubahan dan laporan; jangan memulai ulang workflow atau membaca rujukan yang sama berulang.

## Workflow
Inspeksi pola dan perubahan lokal sebelum mengedit. Selesaikan perubahan yang diminta secara vertikal. Batasi refactor pada yang diperlukan. Update kontrak bila perilaku berubah.
Saat memperbaiki blueprint, gunakan docs/IMPROVEMENT-PLAN.md untuk menjaga tujuan utama dan langkah berikutnya. Catat pembahasan sampingan sebagai keputusan terbuka; jangan menjadikannya penghalang pekerjaan independen atau terus meminta detail proyek yang belum ada. Ingatkan posisi pekerjaan dan lanjutkan item yang sudah diotorisasi; tanyakan hanya keputusan yang diperlukan.
Untuk keputusan yang memang diperlukan, gunakan pilihan interaktif bila lingkungan menyediakannya; sediakan opsi setuju atau perlu penyesuaian dengan konteks yang jelas. Pilihan awal bukan persetujuan sebelum dikirim pengguna. Jika pilihan interaktif tidak tersedia, gunakan pertanyaan teks singkat.
Jalankan pemeriksaan yang sesuai dan laporkan yang lulus, gagal, atau tidak dapat dijalankan beserta alasannya. Jangan mengklaim starter ini sebagai API siap produksi.
Jangan commit secrets, data pelanggan, atau kredensial. Jangan mengubah database produksi atau deploy tanpa otorisasi pengguna.
