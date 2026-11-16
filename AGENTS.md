# Backend AI Instructions

## Konteks Seller Hub

Repository ini adalah backend Seller Hub yang mengadopsi baseline agent. Commerce Foundation didahulukan; login Platform Admin tetap ditunda. Kode feature lama yang tidak sesuai starter diarsipkan, bukan dianggap selesai. Lihat docs/TODO.md untuk pekerjaan teknis BE serta docs/ALIGNMENT-REVIEW.md dan ADR 0013 untuk riwayat penyelarasan. Folder agent legacy/ hanya sejarah, bukan instruksi aktif. Pertahankan perubahan lokal; jangan commit/push tanpa permintaan pengguna.

## Mulai bekerja

- **Orientasi proyek** — Baca `../seller-hub-specs/AGENTS.md`, `docs/PRODUCT.md`, dan `docs/FEATURE-STATUS.md` di specs.
- **Fitur atau perubahan perilaku bisnis** — Gunakan bacaan orientasi, lalu baca spesifikasi fitur terkait dan `docs/FEATURE-WORKFLOW.md` di specs. Baca `docs/ARCHITECTURE.md` dan `docs/CODING-STANDARDS.md` lokal sebelum desain atau implementasi.
- **Tugas teknis lokal** — Mulai dari file terkait dan bagian **Routing tugas**. Buka spesifikasi jika perubahan menyentuh perilaku bisnis, dan cek kontrak API jika perubahan menyentuh integrasi.

Path saudara dihitung dari root repository. Jika tugas memerlukan specs dan checkout-nya tidak tersedia, laporkan prasyarat checkout dan lanjutkan pekerjaan independen; jangan membuat PRODUCT baru dari template atau memakai legacy sebagai pengganti. docs/PRODUCT.md, PRODUCT-VISION.md dan BUSINESS-BACKLOG.md lokal hanya penunjuk sumber bersama.
Baca docs/BASELINE-FEATURES.md saat merencanakan atau membangun aplikasi. Catat kemampuan dasar dan penerapannya pada proyek; jangan menganggap fitur sudah tersedia hanya karena panduannya ada. Baseline ini berasal dari blueprint lintas proyek: domain, schema, permissions, UI admin, provider, timezone, retensi dan jadwal operasional ditetapkan saat adopsi. Profil pada docs/reference/ adalah contoh pilihan, bukan kewajiban universal. Default stack dan konvensi kode tetap berlaku kecuali pengguna mengubahnya.
Instruksi pengguna yang eksplisit mengungguli default starter. Catat perubahan keputusan yang berdampak di ADR. Jangan mengarang domain, schema, permissions, integrasi, atau hasil pengujian.

## Partner analisis dan perancangan fitur

Untuk pekerjaan fitur, ikuti ../seller-hub-specs/docs/FEATURE-WORKFLOW.md untuk perspektif Business Analyst/Product Owner/Architect, analisis kritis, keputusan dan acceptance criteria. Terapkan langkah implementasi melalui .agents/skills/backend-feature/SKILL.md. Standar teknis tetap lokal; fakta bisnis dan keputusan lintas aplikasi diperbarui di specs, tanpa menyalinnya ke backend.

## Sumber utama aturan

| Dokumen | Fungsi dan cakupan |
| --- | --- |
| AGENTS.md | Pintu masuk, routing dan cara bekerja agent. |
| .agents/skills/*/SKILL.md | Langkah pengerjaan tugas dan rujukan standar yang diperlukan. |
| docs/ARCHITECTURE.md | Default stack, struktur, batas komponen, persistence, migrasi dan pola audit. |
| docs/CODING-STANDARDS.md | Penulisan kode, penamaan file/tipe/namespace dan susunan test. |
| docs/API-CONTRACT.md | Kontrak HTTP, envelope, status dan pagination. |
| docs/SECURITY.md | Persyaratan keamanan dan enforcement akses. |
| docs/TESTING.md | Pemilihan boundary, skenario dan kriteria bukti pengujian. |
| docs/LOGGING.md | Cakupan dan prinsip logging umum. |
| docs/BASELINE-FEATURES.md | Kemampuan dasar yang dipetakan saat adopsi proyek. |
| ../seller-hub-specs/docs/ | Produk, business rules, spesifikasi fitur, keputusan lintas aplikasi dan status BE/FE/integrasi. |
| docs/adr/ | Alasan dan riwayat keputusan; status/pengganti menentukan penerapan terkini. |

Ubah aturan pada sumber utamanya, lalu sinkronkan rujukan dan contoh yang terdampak. Skill merujuk aturan tersebut, bukan menetapkan versi tandingan. Bila ditemukan konflik yang tidak terselesaikan oleh instruksi pengguna atau ADR pengganti, laporkan konflik dan tanyakan keputusan sebelum mengerjakan bagian yang bergantung padanya.

## Routing tugas
- CI dan pemeriksaan otomatis: bagian Pemeriksaan CI saat adopsi proyek di docs/SETUP.md, dengan kriteria temuan pada docs/SECURITY.md.
- Adopsi proyek atau bootstrap runtime: docs/SETUP.md; gunakan panduan ini tanpa skill bootstrap tambahan.
- Feature backend: gunakan .agents/skills/backend-feature/SKILL.md. Periksa keselarasan kontrak, controller, UseCase, Domain dan repository sesuai perubahan.
- Endpoint atau kontrak: docs/API-CONTRACT.md dan .agents/skills/api-endpoint/SKILL.md.
- Database: gunakan .agents/skills/stored-procedure/SKILL.md. Periksa parameter, result set, kompatibilitas migrasi, transaksi, audit dan pemulihan sesuai perubahan.
- Pengujian: mulai dari docs/TESTING.md untuk memilih unit atau integration test; gunakan .agents/skills/integration-test/SKILL.md hanya jika boundary HTTP, repository atau database memang diuji.
- Authentication, authorization, atau review keamanan: gunakan docs/SECURITY.md. Untuk review khusus, telusuri input, identitas, data dan efek samping. Laporkan lokasi, bukti, dampak dan perbaikan sesuai bagian Penanganan temuan.
- Logging atau tracing proses: docs/LOGGING.md dan bagian Errors/logs di docs/SECURITY.md.

Untuk setiap perubahan implementasi, cocokkan bagian yang terdampak dengan tabel Routing pemeriksaan keamanan di docs/SECURITY.md dan baca persyaratan yang relevan sebelum mengedit. Ini berlaku juga untuk feature biasa, endpoint, database, upload dan integrasi, tanpa menunggu permintaan review keamanan terpisah. Gabungkan pemeriksaan bila perubahan mencakup beberapa kategori; jangan memaksakan checklist yang tidak terkait.

Untuk tugas lintas bagian, backend-feature menjadi alur utama dan skill spesialis hanya dipakai pada bagian yang terdampak. Endpoint saja tidak perlu seluruh workflow feature; unit test saja tidak memerlukan integration skill. Gabungkan hasil dalam satu perubahan dan laporan; jangan memulai ulang workflow atau membaca rujukan yang sama berulang.

## Workflow
Inspeksi pola dan perubahan lokal sebelum mengedit. Selesaikan perubahan yang diminta secara vertikal. Batasi refactor pada yang diperlukan. Update kontrak bila perilaku berubah.
Untuk tugas Seller Hub, gunakan docs/TODO.md lokal dan ../seller-hub-specs/docs/FEATURE-STATUS.md bersama. docs/IMPROVEMENT-PLAN.md hanya sejarah blueprint. Catat revisi specs/kontrak yang digunakan dan bukti perubahan pada repository asal. Catat pembahasan sampingan sebagai keputusan terbuka; jangan menjadikannya penghalang pekerjaan independen atau terus meminta detail proyek yang belum ada. Ingatkan posisi pekerjaan dan lanjutkan item yang sudah diotorisasi; tanyakan hanya keputusan yang diperlukan.
Untuk keputusan yang memang diperlukan, gunakan pilihan interaktif bila lingkungan menyediakannya; sediakan opsi setuju atau perlu penyesuaian dengan konteks yang jelas. Pilihan awal bukan persetujuan sebelum dikirim pengguna. Jika pilihan interaktif tidak tersedia, gunakan pertanyaan teks singkat.
Jalankan pemeriksaan yang sesuai dan laporkan yang lulus, gagal, atau tidak dapat dijalankan beserta alasannya. Jangan mengklaim starter ini sebagai API siap produksi.
Jangan commit secrets, data pelanggan, atau kredensial. Jangan mengubah database produksi atau deploy tanpa otorisasi pengguna.
