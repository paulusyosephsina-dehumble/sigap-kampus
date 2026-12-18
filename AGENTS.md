# AGENTS.md — Aturan Wajib Agen AI (SIGAP Kampus)

Dokumen ini berisi aturan wajib yang harus dipatuhi oleh setiap agen AI saat mengerjakan proyek **SIGAP Kampus**.

## 1. Acuan Utama
Sebelum mengerjakan task apa pun, agen **wajib** merujuk pada dokumen spesifikasi proyek berikut:
- `docs/PRD.md`
- `docs/ARCHITECTURE.md`
- `docs/TASKS.md`

## 2. Aturan Kerja
- **1 Task per Perintah:** Kerjakan hanya 1 task sesuai instruksi user pada satu waktu.
- **Batasan File:** **DILARANG** mengubah, membuat, atau menghapus file di luar cakupan task yang diminta.
- **Kesederhanaan:** Selalu pilih solusi yang paling sederhana, langsung, dan mudah dipahami sesuai kebutuhan V1.
- **Package:** **DILARANG** menambah atau mengubah dependency/package di `pubspec.yaml` tanpa izin eksplisit dari user.

## 3. Tech Stack & Konfigurasi
- **Framework:** Flutter
- **State Management:** Provider
- **Backend:** Supabase (Auth, PostgreSQL, Storage, RLS)
- **Konfigurasi Environment:** URL dan `ANON_KEY` Supabase wajib disuntikkan melalui `--dart-define` (misalnya `SUPABASE_URL` dan `SUPABASE_ANON_KEY`), bukan file rahasia yang di-commit.

## 4. Keamanan
- **DILARANG** melakukan *hardcode* API key, token, atau password di dalam kode sumber maupun dokumentasi.
- **DILARANG** menggunakan `service_role` key di aplikasi klien Flutter.
- **Hak Akses (RBAC):** Seluruh penegakan hak akses data dan storage wajib melalui **Row Level Security (RLS)** Supabase (bukan hanya validasi di UI/klien).

## 5. Aturan Halaman About
- Halaman **About** wajib menampilkan **NIM dan Nama seluruh anggota kelompok (5 orang)**.

## 6. Aturan Git
- **1 task = 1 commit**.
- Format pesan commit wajib mengikuti pola:
  ```text
  <ID_TASK>: <deskripsi singkat> (<US-AC>)
  ```

## 7. Definition of Done (DoD)
Sebuah task dinyatakan selesai hanya jika seluruh syarat berikut terpenuhi:
1. `flutter analyze` berjalan tanpa error.
2. `flutter test` lulus seluruhnya.
3. Agen wajib menjelaskan perubahan yang dilakukan secara ringkas kepada user.

---

## 8. Pencatatan AI-Log Otomatis (Wajib)
Setiap selesai mengerjakan task atau perbaikan bug, agen **wajib otomatis menambahkan (*append*, jangan hapus catatan lama)** catatan baru ke berkas `docs/ai-log/<Nama_Anggota>.md` dengan format berisi poin-poin berikut:

```markdown
## <Tanggal> — <ID Task>
- **Prompt Asli:** <salin persis perintah user>
- **Tindakan Agen:**
  <maks. 4 baris ringkasan solusi & file yang diubah>
- **Verifikasi Mahasiswa:** [diisi mahasiswa setelah cek di HP & paham kodenya]
```
