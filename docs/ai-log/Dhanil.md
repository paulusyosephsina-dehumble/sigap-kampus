# AI Log — Dhanil

## 2026-12-19 — T07
- **Prompt Asli:** `@[c:\Users\USER\Downloads\KULIAH\SEMESTER 5\PEMROGRAMAN BERBASIS MOBILE\UAS PEMROGRAMAN MOBILE\sigap-kampus-feat-kynan\sigap-kampus] Kerjakan T07 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T07. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Dhanil.md. Jelaskan singkat alur kodenya agar saya paham.`
- **Tindakan Agen:**
  - Membuat `lib/screens/home_screen.dart` (`HomeScreen`) dengan auto-fetch laporan, search bar judul/lokasi, filter chip status (`Semua`/`Menunggu`/`Diproses`/`Selesai`), pull-to-refresh, state loading/kosong/error + banner error refresh, kartu laporan, serta FAB `Buat Laporan` khusus `pelapor`.
  - Membuat `lib/screens/main_shell.dart` (`MainShell`) dengan `BottomNavigationBar` + `IndexedStack` berbasis role (`pelapor`: Beranda, Draft Lokal + badge, Profil & About; `petugas`: Beranda, Profil & About) serta placeholder sementara untuk T10 dan T12 (tombol Logout aktif).
  - Memperbarui `lib/screens/auth_gate.dart` (`AuthGate`) agar sesi aktif langsung diarahkan ke `MainShell(user: user)` dan menghapus `_SessionReadyScreen` sementara.
  - Membuat widget test `test/home_screen_test.dart` (10 skenario). Verifikasi `flutter analyze` & `flutter test` terblokir karena SDK Dart lokal `3.13.2` < syarat `pubspec.yaml` (`^3.13.3`) dan `.dart_tool/package_config.json` belum ada; selain itu `test/auth_screen_test.dart` (di luar cakupan T07) masih menguji teks `_SessionReadyScreen` lama dari T04 tanpa `ReportProvider`.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
