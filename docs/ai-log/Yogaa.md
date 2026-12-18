# AI Log — Yogaa

## 2026-12-18 — T01
- **Prompt Asli:** `@[c:\Users\user\Downloads\sigap-kampus-main\sigap-kampus] Kerjakan T01 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T01. Jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Yogaa.md. Jelaskan singkat alur kodenya.`
- **Tindakan Agen:**
  - Menambahkan 5 package wajib (`provider`, `supabase_flutter`, `image_picker`, `geolocator`, `shared_preferences`) pada `pubspec.yaml`.
  - Membuat `lib/config/supabase_config.dart` untuk membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari `String.fromEnvironment` (`--dart-define`) serta menginisialisasi `Supabase`.
  - Memperbarui `lib/main.dart` (`SigapKampusApp`) untuk memanggil inisialisasi Supabase saat startup dan menampilkan status siap/error konfigurasi secara aman.
  - Memperbarui `test/widget_test.dart` dan memverifikasi `flutter analyze` (0 issue) serta `flutter test` (4/4 test lulus).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]

## 2026-12-18 — T02
- **Prompt Asli:** `@[c:\Users\user\Downloads\sigap-kampus-main\sigap-kampus] Kerjakan T02 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T02. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Yogaa.md. Jelaskan singkat alur kodenya.`
- **Tindakan Agen:**
  - Membuat `lib/core/app_constants.dart` berisi konstanta role (`pelapor`, `petugas`), 3 status tetap (`Menunggu`, `Diproses`, `Selesai`), `statusFilters`, 6 kategori tetap, serta nama tabel/bucket Supabase.
  - Membuat `lib/models/user_profile.dart` (`UserProfile` dengan `fromJson`, `toJson`, `copyWith`, serta getter `isPelapor` dan `isPetugas`).
  - Membuat `lib/models/report_model.dart` (`ReportModel` sesuai skema tabel `reports`, mendukung field nullable `latitude`, `longitude`, `adminNote`, `reporterName`, serta parsing join `profiles`).
  - Menulis unit test di `test/models_test.dart` dan memverifikasi `flutter analyze` (0 issue) serta `flutter test` (14/14 test lulus).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
