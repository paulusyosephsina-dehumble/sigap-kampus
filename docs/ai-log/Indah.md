# AI Log — Indah

## 2026-12-19 — T08
- **Prompt Asli:** `@[c:\Users\indhsntiy\sigap-kampus] Kerjakan T08 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T08. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Indah.md. Jelaskan singkat alur kodenya agar saya paham. Isi baris Verifikasi Mahasiswa: di docs/ai-log/Indah.md, lalu commit:`
- **Tindakan Agen:**
  - Membuat `lib/models/local_draft.dart` (`LocalDraft` dengan `fromJson`/`toJson`, `copyWith`, serta `latitude`/`longitude` nullable) sesuai skema draft lokal PRD.
  - Membuat `lib/repositories/draft_repository.dart` (`DraftRepository` & `DraftFailureException`) untuk baca/simpan/hapus draft pada `shared_preferences` dengan key terisolasi `local_drafts_<user_id>`.
  - Membuat `lib/providers/draft_provider.dart` (`DraftProvider`) dan mendaftarkannya di `MultiProvider` pada `lib/main.dart` untuk isolasi state per akun dan kirim ulang manual ke `ReportRepository` (hapus draft hanya jika upload & insert sukses).
  - Menulis `test/draft_provider_test.dart` (`15/15` test lulus); `flutter analyze` menghasilkan `0` issue di file T08 (`1` info lama di `lib/providers/report_provider.dart`), dan `flutter test` penuh mencatat `94/97` lulus (`3` kegagalan lama di luar cakupan T08: 2 di `test/auth_screen_test.dart` dan 1 di `test/report_provider_test.dart`).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]

## 2026-12-19 — T09
- **Prompt Asli:** `@[c:\Users\indhsntiy\sigap-kampus] Kerjakan T09 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T09. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Indah.md. Jelaskan singkat alur kodenya agar saya paham. Isi Verifikasi Mahasiswa: di docs/ai-log/Indah.md, lalu commit:`
- **Tindakan Agen:**
  - Menambahkan izin `INTERNET`, `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, dan fitur opsional kamera di `android/app/src/main/AndroidManifest.xml`.
  - Membuat `lib/screens/report_form_screen.dart` (`ReportFormScreen`) untuk mode Buat Baru, Edit Laporan Online, dan Edit Draft Lokal lengkap dengan `image_picker` (Kamera utama & Galeri, `imageQuality: 75`, `maxWidth: 1280`), GPS `geolocator` best-effort (timeout 8 detik, fallback `null`), validasi field wajib, aksi Kirim Laporan / Simpan ke Draft Lokal, serta tawaran `Simpan Draft` di SnackBar saat kirim online gagal.
  - Menghubungkan FAB **Buat Laporan** pada `lib/screens/home_screen.dart` agar membuka `ReportFormScreen` (tetap menghormati callback `onCreateReport` bila diberikan).
  - Menulis `test/report_form_screen_test.dart` (`9/9` lulus); `flutter analyze --no-pub` menghasilkan `0` issue di file T09 (`1` info lama di `lib/providers/report_provider.dart`), dan `flutter test --no-pub` mencatat `103/106` lulus (`3` kegagalan lama di luar cakupan T09: 2 di `test/auth_screen_test.dart`, 1 di `test/report_provider_test.dart`).
- **Verifikasi Mahasiswa:** [GPS,Galeri,Kamera,dan draft simpan sudah berfungsi dengan baik]

## 2026-12-19 — T10
- **Prompt Asli:** `@[c:\Users\indhsntiy\sigap-kampus] Kerjakan T10 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T10. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Indah.md. Jelaskan singkat alur kodenya agar saya paham. Uji coba form buat laporan (unggah foto, ambil GPS, simpan draft, dan kirim laporan), isi Verifikasi Mahasiswa: di docs/ai-log/Indah.md, lalu push:`
- **Tindakan Agen:**
  - Membuat `lib/screens/draft_list_screen.dart` (`DraftListScreen`) dengan daftar draft terisolasi per `user_id`, pull-to-refresh, thumbnail foto lokal (plus fallback `Foto hilang` & penolakan kirim bila file lokal hilang), tombol **Kirim** manual (loading + refresh Beranda), **Edit** ke `ReportFormScreen`, dan **Hapus** dengan dialog konfirmasi.
  - Memperbarui `lib/screens/main_shell.dart` agar tab **Draft Lokal** otomatis merender `DraftListScreen` untuk `pelapor`, memuat draft akun aktif via `DraftProvider`, serta menampilkan badge jumlah draft dinamis (tetap kompatibel dengan parameter `draftBadgeCount` & tanpa tab draft untuk `petugas`).
  - Menulis `test/draft_list_screen_test.dart` (`9/9` lulus melalui `flutter test --no-pub test/draft_list_screen_test.dart`).
  - `flutter analyze` dan test penuh dihentikan sesuai instruksi karena proses awal berjalan terlalu lama; jalankan keduanya secara lokal sebelum commit/push.
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
