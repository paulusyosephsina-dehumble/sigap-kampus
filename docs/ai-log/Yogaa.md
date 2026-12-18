# AI Log — Yogaa

## 2026-12-18 — T01
- **Prompt Asli:** `@[c:\Users\user\Downloads\sigap-kampus-main\sigap-kampus] Kerjakan T01 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T01. Jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Yogaa.md. Jelaskan singkat alur kodenya.`
- **Tindakan Agen:**
  - Menambahkan 5 package wajib (`provider`, `supabase_flutter`, `image_picker`, `geolocator`, `shared_preferences`) pada `pubspec.yaml`.
  - Membuat `lib/config/supabase_config.dart` untuk membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari `String.fromEnvironment` (`--dart-define`) serta menginisialisasi `Supabase`.
  - Memperbarui `lib/main.dart` (`SigapKampusApp`) untuk memanggil inisialisasi Supabase saat startup dan menampilkan status siap/error konfigurasi secara aman.
  - Memperbarui `test/widget_test.dart` dan memverifikasi `flutter analyze` (0 issue) serta `flutter test` (4/4 test lulus).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
