# Arsitektur Sistem — SIGAP Kampus (V1)

Dokumen ini menjadi acuan teknis implementasi aplikasi Flutter **SIGAP Kampus** berdasarkan `docs/PRD.md` dan `AGENTS.md`.

---

## 1. Arsitektur Lapisan (Screen – Provider – Repository – Data Source)

Aplikasi menggunakan pola arsitektur berlapis (*layered architecture*) agar logika UI, state, akses API, dan penyimpanan lokal terpisah rapi:

```text
Screens & Widgets (UI)
        │  memanggil aksi & listen state (Consumer / context.watch)
        ▼
Providers (ChangeNotifier: AuthProvider, ReportProvider, DraftProvider)
        │  mengelola loading, error, filter, & orkestrasi data
        ▼
Repositories (AuthRepository, ReportRepository, DraftRepository)
        │  abstraksi operasi bisnis & mapping Model <-> JSON
        ▼
Data Sources
  ├── Supabase (Auth, PostgreSQL + RLS, Storage bucket `report-photos`)
  └── Local Storage (`shared_preferences` terikat `user_id` + path foto lokal)
```

- **Models (`lib/models/`):** `UserProfile`, `ReportItem`, `LocalDraft`, serta konstanta kategori & status tetap.
- **Repositories (`lib/repositories/`):** Menjembatani Provider dengan `SupabaseClient` dan `SharedPreferences` (tanpa logika UI).
- **Providers (`lib/providers/`):** Menyimpan state aplikasi, status loading/error, filter pencarian, dan role aktif (`pelapor` / `petugas`).
- **Screens (`lib/screens/`):** Merender UI berdasarkan state Provider serta menegakkan visibilitas menu sesuai role.

---

## 2. Daftar 6 Screen & Alur Navigasi

| No | Screen | Akses Role | Fungsi Utama |
| :-: | :--- | :--- | :--- |
| 1 | **AuthScreen** (Login & Register) | Belum login | Login email/password & daftar akun baru (otomatis `pelapor`). |
| 2 | **Beranda (`HomeScreen`)** | `pelapor`, `petugas` | Daftar semua laporan, search judul/lokasi, filter status (`Semua`, `Menunggu`, `Diproses`, `Selesai`), FAB buat laporan (`pelapor`). |
| 3 | **Buat / Edit Laporan (`ReportFormScreen`)** | `pelapor` | Form foto (Kamera/Galeri), GPS opsional (`null` fallback), kategori tetap, kirim online atau simpan draft lokal. |
| 4 | **Detail & Tindak Lanjut (`ReportDetailScreen`)** | `pelapor`, `petugas` | Detail laporan lengkap; tombol Edit/Hapus (`pelapor` jika milik sendiri & `Menunggu`); form ubah status + `admin_note` wajib (`petugas`). |
| 5 | **Daftar Draft Lokal (`DraftListScreen`)** | `pelapor` | Daftar draft milik `user_id` aktif; aksi Kirim manual saat online, Edit, atau Hapus draft. |
| 6 | **Profil & About (`ProfileAboutScreen`)** | `pelapor`, `petugas` | Info akun (nama, email, role), tombol Logout, deskripsi aplikasi, serta **NIM & Nama 5 anggota kelompok**. |

**Alur Navigasi Utama:**
- **Startup:** `AuthGate` mengecek sesi aktif Supabase → belum login ke `AuthScreen`; sudah login memuat `profiles` lalu masuk ke shell navigasi utama (*BottomNavigationBar*).
- **Navigasi Tab `pelapor`:** `Beranda` ↔ `Draft Lokal` ↔ `Profil & About`.
- **Navigasi Tab `petugas`:** `Beranda` ↔ `Profil & About`.
- **Rute Stack:** Dari `Beranda` (FAB) atau `Draft Lokal` (Edit) → push `ReportFormScreen`. Dari `Beranda` (tap item) → push `ReportDetailScreen` → (jika Edit oleh `pelapor`) push `ReportFormScreen`.

---

## 3. Rencana Database & Storage Supabase

### Skema Tabel & Relasi (`public`)
- **`profiles`** *(1-to-1 dengan `auth.users`)*
  - `id` (`uuid`, PK, FK → `auth.users.id`), `full_name` (`text`), `role` (`text`, default `'pelapor'`, nilai: `'pelapor'` | `'petugas'`).
  - Diisi otomatis oleh *database trigger* `on_auth_user_created` saat register (`role` selalu `'pelapor'`).
- **`reports`** *(many-to-1 ke `profiles`)*
  - `id` (`uuid`, PK, `gen_random_uuid()`), `user_id` (`uuid`, FK → `profiles.id`), `title` (`text`), `description` (`text`), `category` (`text`), `location_text` (`text`), `latitude` (`double precision`, nullable), `longitude` (`double precision`, nullable), `photo_url` (`text`), `status` (`text`, default `'Menunggu'`), `admin_note` (`text`, nullable), `created_at` (`timestamptz`, default `now()`).

### Ringkasan RLS & Storage Bucket `report-photos`
- **RLS `reports`:**
  - `SELECT`: semua user terautentikasi dapat melihat seluruh laporan.
  - `INSERT`: hanya `pelapor` dengan `auth.uid() = user_id` dan `status = 'Menunggu'`.
  - `UPDATE` / `DELETE` (`pelapor`): hanya pemilik (`auth.uid() = user_id`) selama `status = 'Menunggu'`.
  - `UPDATE` (`petugas`): dapat memperbarui `status` dan `admin_note` (wajib terisi) pada semua laporan.
- **Storage Bucket `report-photos`:**
  - Menyimpan foto kerusakan pada path `<user_id>/<timestamp>.jpg`.
  - Upload/hapus dibatasi ke folder `auth.uid()` milik user terautentikasi; URL foto (`photo_url`) disimpan pada tabel `reports`.

---

## 4. Konfigurasi Environment & Cara Rilis APK

Kredensial Supabase **wajib** disuntikkan via `--dart-define` (dilarang *hardcode* atau memakai `service_role`):

- **Jalankan mode debug:**
  ```bash
  flutter run \
    --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
    --dart-define=SUPABASE_ANON_KEY=<anon-key>
  ```
- **Build APK rilis (Android):**
  ```bash
  flutter build apk --release \
    --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
    --dart-define=SUPABASE_ANON_KEY=<anon-key>
  ```
  Output APK berada di `build/app/outputs/flutter-apk/app-release.apk`. Pastikan `flutter analyze` tanpa error dan `flutter test` lulus sebelum build.

---

## 5. Daftar Package Minimal

| Package | Alasan Kebutuhan |
| :--- | :--- |
| `provider` | State management utama sesuai aturan arsitektur proyek (`ChangeNotifier`). |
| `supabase_flutter` | Klien resmi Supabase untuk Auth, query PostgreSQL (RLS), dan Storage upload. |
| `image_picker` | Mengambil foto kerusakan dari Kamera (opsi utama) dan Galeri. |
| `geolocator` | Mengambil koordinat GPS opsional (`latitude`, `longitude`) dengan fallback `null`. |
| `shared_preferences` | Menyimpan daftar Draft Lokal secara ringan dengan key terisolasi per `user_id`. |
