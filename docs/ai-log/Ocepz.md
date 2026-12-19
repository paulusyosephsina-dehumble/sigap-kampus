# AI Log — Ocepz

## 2026-12-19 — T11
- **Prompt Asli:** `@[c:\Users\user\Downloads\sigap-kampus-main\sigap-kampus] Kerjakan T11 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T11. Tulis unit test bila relevan, jalankan flutter analyze --no-pub dan test khusus T11, lalu otomatis catat ke docs/ai-log/Ocepz.md. Jelaskan singkat alur kodenya agar saya paham.`
- **Tindakan Agen:**
  - Membuat `lib/screens/report_detail_screen.dart` (`ReportDetailScreen`) yang menampilkan detail lengkap laporan (foto dengan loading/error fallback, status, kategori, judul, pelapor, waktu, deskripsi, lokasi, koordinat GPS atau fallback `null`, serta catatan tindak lanjut petugas jika ada).
  - Menambahkan tombol **Edit Laporan** (navigasi ke `ReportFormScreen` mode edit) dan **Hapus Laporan** (dialog konfirmasi + `ReportProvider.deleteReport`) hanya untuk `pelapor` pemilik laporan saat status `Menunggu`, serta panel tindak lanjut khusus `petugas` dengan pilihan status (`Menunggu`/`Diproses`/`Selesai`) dan validasi wajib catatan tindak lanjut (menolak kosong/spasi).
  - Menghubungkan `_handleReportTap` di `lib/screens/home_screen.dart` agar membuka `ReportDetailScreen` (tetap menghormati callback `onReportTap` jika diberikan) serta menulis 12 widget test di `test/report_detail_screen_test.dart`.
  - `flutter analyze --no-pub` menghasilkan `0` issue pada file T11 (`1` info lama di `lib/providers/report_provider.dart:1:8`); eksekusi `flutter test --no-pub test/report_detail_screen_test.dart` gagal akibat disk `C:` penuh (`OS Error: There is not enough space on the disk, errno = 112`, tersisa ~94 MB setelah membersihkan temp folder batal) sehingga perlu dijalankan ulang setelah ruang disk dikosongkan.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]

## 2026-12-19 — T12
- **Prompt Asli:** `@[c:\Users\user\Downloads\sigap-kampus-main\sigap-kampus] Kerjakan T12 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T12. Tulis unit test bila relevan, jalankan flutter analyze --no-pub dan test khusus T12, lalu otomatis catat ke docs/ai-log/Ocepz.md. Jelaskan singkat alur kodenya agar saya paham.`
- **Tindakan Agen:**
  - Membuat `lib/screens/profile_about_screen.dart` (`ProfileAboutScreen` & `TeamMember`) yang menampilkan kartu akun aktif (nama, email, `Role: Pelapor`/`Petugas`), tombol **Keluar** dengan dialog konfirmasi dan feedback error SnackBar, deskripsi SIGAP Kampus V1, serta daftar 5 anggota kelompok berbasis nama PIC `docs/TASKS.md` (dengan placeholder NIM/nama lengkap karena data asli belum ada di repo).
  - Mengganti `_ProfilePlaceholderScreen` di `lib/screens/main_shell.dart` menjadi `ProfileAboutScreen(user: widget.user)` dan menghapus import `provider`/`auth_provider.dart` yang tidak lagi terpakai.
  - Menulis 8 widget test di `test/profile_about_screen_test.dart` (tampilan akun `pelapor`/`petugas`, deskripsi V1 & 5 anggota, batal/setuju dialog Logout, error SnackBar, tombol disabled saat loading, dan integrasi `MainShell`).
  - `flutter analyze --no-pub` menghasilkan `0` issue pada file T12 (`1` info lama di `lib/providers/report_provider.dart:1:8`); `flutter test --no-pub test/profile_about_screen_test.dart` lulus seluruhnya (`8/8`). Catatan: `test/home_screen_test.dart` (di luar cakupan T12) perlu disesuaikan kemudian karena pengujian lama menekan `Keluar` tanpa melewati dialog konfirmasi.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
