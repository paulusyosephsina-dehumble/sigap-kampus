# AI Log — Kynan

## 2026-12-18 — T03
- **Prompt Asli:** `@[c:\Users\komang kynan\Downloads\sigap-kampus-main\sigap-kampus-main\sigap-kampus] Kerjakan T03 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T03. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Kynan.md. Jelaskan singkat alur kodenya agar saya paham.`
- **Tindakan Agen:**
  - Membuat `lib/repositories/auth_repository.dart` (`AuthRepository` & `AuthFailureException`) untuk login, register (`pelapor`), logout via Supabase Auth, dan pembacaan role dari tabel `profiles`.
  - Membuat `lib/providers/auth_provider.dart` (`AuthProvider`) untuk mengelola state `currentUser`, `isLoading`, `isInitialized`, `errorMessage`, `infoMessage`, serta cek role `isPelapor` dan `isPetugas`.
  - Menulis unit test menggunakan `FakeAuthRepository` di `test/auth_provider_test.dart` (15 skenario state startup, login, register, logout, loading, error, dan role).
  - Memverifikasi `flutter analyze` (0 issue) dan `flutter test` (29/29 test lulus).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]

## 2026-12-18 — T04
- **Prompt Asli:** `@[c:\Users\komang kynan\Downloads\sigap-kampus-main\sigap-kampus-main\sigap-kampus] Kerjakan T04 sesuai docs/TASKS.md, docs/ARCHITECTURE.md, dan AGENTS.md. Hanya ubah file yang diizinkan di T04. Tulis unit test bila relevan, jalankan flutter analyze dan flutter test, lalu otomatis catat ke docs/ai-log/Kynan.md. Jelaskan singkat alur kodenya agar saya paham.`
- **Tindakan Agen:**
  - Membuat `lib/screens/auth_screen.dart` (`AuthScreen`) untuk form Login & Register (validasi nama/email/password min. 6 karakter/konfirmasi password, toggle visibilitas password, banner loading/error/info, tanpa pilihan role).
  - Membuat `lib/screens/auth_gate.dart` (`AuthGate`) untuk routing startup berbasis `AuthProvider` (`isInitialized`, `currentUser`, dan tampilan sementara info sesi & role `pelapor`/`petugas` dengan tombol logout).
  - Memperbarui `lib/main.dart` (`SigapKampusApp`) untuk membungkus aplikasi dengan `MultiProvider` (`AuthProvider`) dan menampilkan `AuthGate` saat inisialisasi Supabase berhasil.
  - Menulis widget test di `test/auth_screen_test.dart` (8 skenario) serta memverifikasi `flutter analyze` (`No issues found!`) dan `flutter test` (`37/37` test lulus).
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
