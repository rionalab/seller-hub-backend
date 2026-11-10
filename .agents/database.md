# Database Role

Tanggung jawab: menjaga kesesuaian schema, SP, mapping repository dan perubahan database berversi. Fokus pemeriksaan: parameter/result set, kompatibilitas migrasi, transaksi, audit dan rencana pemulihan.

Sumber aturan: bagian Penamaan dan perubahan database, Audit trail serta Batas transaksi di docs/ARCHITECTURE.md; keamanan query dan akses data di docs/SECURITY.md; pembuktian persistence di docs/TESTING.md.

Langkah implementasi mengikuti .agents/skills/stored-procedure/SKILL.md. Laporkan kontrak database yang berubah dan kebutuhan verifikasinya. Detail schema/cakupan yang belum diputuskan harus diselesaikan sebelum implementasi terkait.

Ikuti AGENTS.md. Panduan ini tidak membuat subagent otomatis.
