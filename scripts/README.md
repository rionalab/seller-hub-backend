# Panduan menjalankan script

Folder ini berisi pintu masuk untuk developer dan script internal. Untuk pemakaian biasa, jalankan file `.bat` sesuai kebutuhan di tabel berikut. Tidak perlu membuka Visual Studio.

## Script yang dijalankan langsung

Perintah di bawah dijalankan dari root `seller-hub-backend` melalui PowerShell atau terminal VS Code. Buka terminal terlebih dahulu agar output tetap terlihat setelah script selesai. Di CMD, awalan `.\` boleh dihilangkan.

| Kebutuhan | Perintah | Yang dilakukan |
| --- | --- | --- |
| Setup database lokal pertama kali / mengganti koneksi lokal | `.\scripts\setup-db.bat` | Meminta server dan nama DB, memakai akun Windows, menawarkan pembuatan DB, menjalankan migration, lalu menyimpan koneksi API dan migrator setelah sukses. |
| Menerapkan migration baru | `.\scripts\deploy-db.bat` | Memakai koneksi tersimpan atau override environment, lalu menjalankan SQL yang belum tercatat. Tidak ada konfirmasi target interaktif. |
| Memeriksa build | `.\scripts\build.bat` | Build solution dalam konfigurasi Release; tidak menjalankan migration. |
| Menjalankan pengujian | `.\scripts\test.bat` | Menjalankan pengujian tooling lalu test .NET. Pengujian tooling DB memakai stub, bukan deployment SQL Server. |
| Menyalakan API | `.\scripts\run.bat` | Menjalankan API Development pada `http://localhost:5080`. Hentikan dengan Ctrl+C. Tidak menjalankan migration. |
| Menyalakan API sambil coding | `.\scripts\run-watch.bat` | Menjalankan API dengan pemantauan perubahan kode. Pilih ini atau run.bat, tidak perlu keduanya sekaligus. |
| Memperbarui kontrak OpenAPI | `.\scripts\generate-contract.bat` | Menjalankan test ekspor kontrak dan memperbarui `docs/openapi.json`, tanpa database. |

API tetap memerlukan konfigurasi Authentication:Authority dan Authentication:Audience; setup DB tidak mengisi konfigurasi tersebut. Semua perintah .NET memerlukan SDK yang kompatibel dengan `global.json`.

## Script internal dan peninggalan

| File / komponen | Perlakuan |
| --- | --- |
| `database.ps1` | Implementasi internal setup/deploy. Dipanggil oleh kedua wrapper DB; tidak perlu dijalankan manual dalam pemakaian biasa. |
| `run-identity.bat` | Peninggalan untuk memberi pesan bahwa login Identity diarsipkan. Tidak menyalakan layanan dan keluar dengan kode gagal. Gunakan run.bat untuk API aktif. |
| `../src/Seller.Database` | Program migrator .NET dengan library DbUp, dipanggil oleh database.ps1. Bukan layanan yang harus dibiarkan berjalan. |
| `../database/migrations/*.sql` | Bahan migration untuk DbUp. Tambahkan SQL di sini, lalu gunakan deploy-db.bat; menjalankan SQL langsung di SSMS tidak memperbarui journal DbUp. |

## Urutan penggunaan database

1. Pastikan SQL Server berjalan dan `dotnet --version` berhasil dari root repository.
2. Jalankan setup-db.bat dan konfirmasi server/database tujuan. Setup langsung menerapkan seluruh migration yang belum tercatat, bukan hanya menyimpan koneksi.
3. Pastikan muncul pesan `Setup selesai. Koneksi API dan migrator tersimpan di User Secrets, di luar repository.`
4. Saat menambah atau mengubah schema/SP, buat file migration baru dengan nomor yang belum dipakai. Jangan edit script yang sudah diterapkan.
5. Jalankan deploy-db.bat untuk menerapkan perubahan tersebut. Pastikan muncul `Database migrations completed.`

Tidak perlu menjalankan deploy lagi tepat setelah setup sukses jika tidak ada migration baru. Migration gagal bisa menyisakan script sebelumnya yang sudah commit karena transaksi berlaku per script.

Kedua wrapper DB berhenti menunggu tombol jika gagal, sehingga error bisa dibaca saat double-click. Untuk otomasi, gunakan `deploy-db.bat --no-pause`. Opsi yang sama pada setup hanya menghilangkan jeda error; pertanyaan wizard tetap ada. Script lain tidak memiliki jeda tersebut.

Detail koneksi, credential, pemeriksaan hasil dan troubleshooting: [Panduan database](../../seller-hub-specs/docs/BE/DATABASE.md).
## Pengujian STORE-02 dan email lokal

- `test-products.bat` membangun Debug lalu menjalankan 15 kelompok tes katalog HTTP/LocalDB dalam database sementara. Prasyarat sama dengan harness STORE-02. Kontrak, Postman dan breakpoint: [panduan produk](../../seller-hub-specs/docs/features/products.md).

- `mail-local.bat` menjalankan SMTP development 127.0.0.1:1025 dan inbox http://127.0.0.1:8025. Node.js diperlukan. Buka terminal terpisah sebelum mengundang pegawai. Pesan hanya di memori.
- `test-store-access.bat` membangun Debug lalu menjalankan tes HTTP + LocalDB + SMTP dengan database sementara dan cleanup otomatis. Memerlukan SDK sesuai global.json, SQL LocalDB, sqlcmd dan Node.js. Port tes 51983, 11025 dan 18025 harus kosong.
- Setup, penggunaan UI, Postman dan breakpoint ada di [panduan STORE-02](../../seller-hub-specs/docs/features/store-access-implementation.md).
