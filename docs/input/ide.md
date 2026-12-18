# Ide: SIGAP Kampus (Sistem Pelaporan & Pemantauan Penanganan Fasilitas Kampus)

## Pengguna
1. **Pelapor (Mahasiswa / Warga Kampus):** Mendaftar dan login untuk melaporkan kerusakan fasilitas kampus serta memantau progres penanganannya.
2. **Petugas / Admin (Bagian Sarana Prasarana):** Login untuk meninjau laporan masuk, memperbarui status penanganan, dan menambahkan catatan tindak lanjut.

## Masalah
Kerusakan fasilitas kampus (AC mati, proyektor rusak, lampu padam, kursi patah, kebocoran air) selama ini hanya dikeluhkan di grup WhatsApp tanpa bukti foto jelas, titik lokasi pasti, dan status penanganan. Akibatnya laporan tenggelam dan pelapor tidak tahu apakah keluhan sudah ditangani.

## Yang Diharapkan Bisa Dilakukan (Minimal 5 Screen Fungsional)
1. **Screen Login & Register:** Autentikasi Pelapor dan Petugas.
2. **Screen Beranda (Daftar Laporan):** Melihat daftar laporan masuk, mencari berdasarkan kata kunci judul/lokasi, dan filter status (`Semua`, `Menunggu`, `Diproses`, `Selesai`).
3. **Screen Buat / Edit Laporan (Pelapor):** Memotret kerusakan via Kamera, mengambil koordinat GPS otomatis (dengan fallback teks lokasi gedung), memilih kategori, mengirim ke Supabase, atau menyimpan sebagai Draft Lokal jika offline.
4. **Screen Detail Laporan & Tindak Lanjut:** Melihat foto, koordinat, dan catatan penanganan. Pelapor bisa edit/hapus miliknya sendiri HANYA jika status masih `Menunggu`. Petugas bisa mengubah status (`Diproses`/`Selesai`) dan mengisi catatan tindak lanjut.
5. **Screen Daftar Draft Lokal & Profil/About:** Mengelola draft laporan yang tersimpan lokal saat offline untuk dikirim saat online, serta menampilkan informasi akun dan NIM + Nama seluruh anggota kelompok.

## Batasan
- Aplikasi Android menggunakan Flutter (Provider) dan Supabase (Auth, PostgreSQL, Storage, RLS) + penyimpanan lokal sederhana (`shared_preferences`/`sqflite`) untuk Draft Lokal.
- **TIDAK masuk Versi 1:** Peta interaktif (Google Maps), chat/komentar antar pengguna, rating/ulasan, dan push notification.