# Arsip Seller Hub

Folder ini menyimpan panduan, kontrak, status dan kode terdahulu untuk referensi sejarah. Bukan sumber instruksi aktif. Ikuti AGENTS.md dan docs/ pada root proyek.

runtime-before-alignment menyimpan Modules, Shared, registrasi DI, Program dan test sebelum penyelarasan. Folder ini di luar src/tests aktif dan tidak masuk solution. Tidak ada secrets/bin/obj yang disalin. Pemulihan fitur harus melalui review standar terbaru, bukan menyalin kembali seluruh scaffold.

Migration SQL lama tetap dipelihara pada database/migrations dengan identitas resource yang sama untuk kompatibilitas journal; pengarsipan endpoint tidak menghapus object pada database.
