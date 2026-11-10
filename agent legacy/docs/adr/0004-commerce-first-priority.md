# ADR 0004: Commerce Foundation sebelum kelanjutan login admin

- Date: 10 November 2026.
- Status: Accepted by user.
- Context: Visi produk baru menempatkan Commerce Foundation sebagai fase pertama, sementara TODO sebelumnya menetapkan Identity/login Platform Admin sebagai fokus coding berikutnya. Assistant meminta konfirmasi atas perbedaan urutan ini.
- User decision: "Dahulukan Commerce; pekerjaan login admin ditunda".
- Decision: Prioritaskan Commerce Foundation; tunda kelanjutan login Platform Admin. Pertahankan scaffolding Identity yang sudah ada. Keputusan ini menggantikan prioritas kerja Identity-first di TODO sebelumnya, bukan arsitektur ADR 0003 atau keputusan memakai Identity provider sendiri.
- Consequences: Tentukan konteks Seller, tenancy, customer ownership, kontrak dan acceptance criteria fitur Commerce sebelum implementasi. Urutan fitur Commerce secara detail belum diputuskan. Penundaan login tidak menghapus authorization atau mengizinkan akses data bisnis tanpa batas tenant/ownership yang ditetapkan.
- Scope: Penggabungan dokumentasi dan perubahan prioritas saja; tidak mengimplementasikan fitur, mengubah schema, menjalankan migrasi, atau menyatakan API siap produksi.
