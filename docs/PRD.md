# Product Requirements Document (PRD) — SIGAP Kampus (V1)

**Nama Produk:** SIGAP Kampus (Sistem Pelaporan & Pemantauan Penanganan Fasilitas Kampus)  
**Versi Dokumen:** 1.0  
**Platform Target:** Android (Flutter)  
**Stack Utama:** Flutter (Provider), Supabase (Auth, PostgreSQL, Storage, RLS), Penyimpanan Lokal (`shared_preferences` / `sqflite`)

---

## 1. Ringkasan Eksekutif & Latar Belakang

### 1.1 Masalah
Selama ini laporan kerusakan fasilitas kampus (seperti AC mati, proyektor rusak, lampu padam, kursi patah, dan kebocoran air) hanya disampaikan melalui grup WhatsApp. Cara tersebut menyebabkan:
- Tidak ada bukti foto yang terstruktur dan mudah ditelusuri.
- Titik lokasi kerusakan tidak tercatat secara konsisten.
- Laporan mudah tenggelam oleh percakapan lain.
- Pelapor tidak memperoleh kepastian status apakah laporan sudah diterima, sedang ditangani, atau sudah selesai.

### 1.2 Solusi (V1)
SIGAP Kampus menyediakan aplikasi mobile Android terpusat untuk:
1. Memudahkan **Pelapor** mengirim laporan kerusakan fasilitas kampus lengkap dengan foto, kategori, lokasi gedung, dan koordinat GPS opsional (serta dukungan **Draft Lokal** saat offline).
2. Memberikan transparansi daftar laporan masuk beserta status penanganannya kepada seluruh pengguna yang login guna mencegah laporan ganda.
3. Memudahkan **Petugas / Admin (Bagian Sarana Prasarana)** meninjau laporan, memperbarui status penanganan, dan mencatat tindak lanjut secara terstruktur.

---

## 2. Pengguna, Peran (Role), & Hak Akses

### 2.1 Daftar Peran
1. **`pelapor` (Mahasiswa / Warga Kampus)**
   - Mendaftar melalui Screen Register (otomatis mendapat role default `'pelapor'`).
   - Login ke aplikasi dan melihat seluruh laporan yang masuk di kampus.
   - Membuat laporan kerusakan baru (kirim langsung ke Supabase atau simpan ke Draft Lokal).
   - Mengelola Draft Lokal miliknya sendiri (edit, hapus, kirim manual saat online).
   - Mengedit atau menghapus laporan miliknya sendiri **hanya jika status masih `'Menunggu'`**.
2. **`petugas` (Admin / Bagian Sarana Prasarana)**
   - Akun dibuat melalui Supabase (register standar lalu kolom `role` pada tabel `profiles` diubah langsung menjadi `'petugas'` lewat Dashboard Supabase).
   - Login ke aplikasi dan melihat seluruh laporan yang masuk di kampus.
   - **Tidak memiliki** tombol atau akses untuk membuat laporan baru maupun mengelola Draft Lokal (fokus pada pemrosesan laporan).
   - Meninjau detail laporan, mengubah status penanganan (`'Menunggu'`, `'Diproses'`, `'Selesai'`), dan wajib mengisi catatan tindak lanjut setiap kali menyimpan perubahan status.

### 2.2 Matriks Hak Akses (RBAC)

| Fitur / Aksi | `pelapor` | `petugas` |
| :--- | :---: | :---: |
| Register akun baru (role default `'pelapor'`) | Ya | Tidak (via DB Dashboard) |
| Login & Logout | Ya | Ya |
| Melihat daftar seluruh laporan di Beranda | Ya | Ya |
| Mencari & memfilter laporan di Beranda | Ya | Ya |
| Melihat Detail Laporan | Ya | Ya |
| Membuat Laporan baru | Ya | Tidak |
| Menyimpan & mengelola Draft Lokal (per `user_id`) | Ya | Tidak |
| Mengedit Laporan sendiri (saat status `'Menunggu'`) | Ya | Tidak |
| Menghapus Laporan sendiri (saat status `'Menunggu'`) | Ya | Tidak |
| Mengedit / menghapus Laporan milik orang lain | Tidak | Tidak |
| Mengubah status & mengisi catatan tindak lanjut | Tidak | Ya |
| Melihat Profil akun & halaman About Kelompok | Ya | Ya |

---

## 3. Ruang Lingkup Versi 1 (Scope Boundaries)

### 3.1 Termasuk dalam V1 (In-Scope)
- Autentikasi email & password menggunakan Supabase Auth (Login, Register `'pelapor'`, Logout, sesi persisten).
- Daftar seluruh laporan kampus dengan pencarian kata kunci (`judul` / `lokasi`) dan filter status (`Semua`, `Menunggu`, `Diproses`, `Selesai`).
- Pembuatan & pengeditan laporan oleh Pelapor dengan foto via `image_picker` (Kamera sebagai opsi utama + Galeri), kategori tetap (*hardcoded*), teks lokasi gedung, dan pengambilan koordinat GPS otomatis dengan fallback `null` jika gagal/ditolak.
- Penyimpanan Draft Lokal terikat `user_id` untuk kondisi offline, dengan pengiriman ulang **manual** oleh Pelapor saat online.
- Detail laporan lengkap beserta manajemen tindak lanjut oleh Petugas (perubahan status fleksibel antar `Menunggu`, `Diproses`, `Selesai` + wajib catatan tindak lanjut teks).
- Informasi akun pengguna dan informasi kelompok (NIM + Nama seluruh anggota kelompok).

### 3.2 Tidak Termasuk dalam V1 (Out-of-Scope)
- Peta interaktif (Google Maps / OpenStreetMap view).
- Fitur chat atau kolom komentar antar pengguna pada laporan.
- Fitur rating atau ulasan hasil perbaikan.
- Push notification (FCM / local scheduled notification).
- Auto-sync Draft Lokal secara otomatis di background.
- CRUD atau manajemen kategori kerusakan secara dinamis oleh Admin/Petugas.
- Upload foto bukti hasil perbaikan oleh Petugas.
- Pembuatan laporan kerusakan oleh akun Petugas.
- Pendaftaran mandiri sebagai Petugas di aplikasi.

---

## 4. Alur Pengguna Utama (User Flows)

### 4.1 Alur Autentikasi & Penentuan Role
1. Aplikasi mengecek sesi aktif Supabase saat startup.
2. Jika belum login, tampilkan **Screen Login** (dengan tautan ke **Screen Register**).
3. Saat Register berhasil, profil user dibuat dengan `role = 'pelapor'`, lalu diarahkan masuk ke aplikasi (atau diminta verifikasi/login sesuai konfigurasi Auth Supabase).
4. Setelah login, aplikasi mengambil data `profiles` user untuk menentukan `role` (`'pelapor'` atau `'petugas'`) dan menyimpannya di state Provider agar UI menyesuaikan hak akses.

### 4.2 Alur Pelaporan Kerusakan & Draft Lokal (`pelapor`)
1. Di **Beranda**, Pelapor menekan tombol **Buat Laporan**.
2. Pelapor memilih foto kerusakan melalui `image_picker` (pilihan utama: **Kamera**, opsi tambahan: **Galeri**).
3. Aplikasi mencoba mengambil koordinat GPS (`latitude`, `longitude`) secara otomatis. Jika GPS mati, timeout, atau izin ditolak, proses tetap berlanjut dengan nilai koordinat `null` selama teks lokasi gedung diisi.
4. Pelapor mengisi judul, deskripsi, memilih kategori dari daftar tetap, dan mengisi teks lokasi gedung.
5. Pelapor memilih salah satu aksi:
   - **Kirim Laporan:** Jika online, foto diunggah ke Supabase Storage lalu data laporan disimpan ke PostgreSQL dengan status awal `'Menunggu'`. Jika gagal karena tidak ada koneksi internet, aplikasi menawarkan/memudahkan penyimpanan ke **Draft Lokal**.
   - **Simpan sebagai Draft Lokal:** Data laporan (termasuk path file foto lokal) disimpan ke penyimpanan lokal dengan key yang terikat pada `user_id` yang sedang login.
6. Saat kembali online, Pelapor membuka **Screen Daftar Draft Lokal**, meninjau/mengedit draft bila perlu, lalu menekan tombol **Kirim** secara manual untuk mengirimnya ke Supabase. Jika berhasil terkirim, draft tersebut dihapus dari penyimpanan lokal.

### 4.3 Alur Edit & Hapus Laporan (`pelapor`)
1. Pelapor membuka **Screen Detail Laporan** pada laporan miliknya sendiri.
2. Jika status masih `'Menunggu'`, tombol **Edit** dan **Hapus** ditampilkan.
3. Jika Pelapor menekan **Edit**, form terbuka dengan data laporan saat ini dan perubahan disimpan kembali ke Supabase (dengan validasi status di server/RLS tetap `'Menunggu'`).
4. Jika Pelapor menekan **Hapus**, dialog konfirmasi muncul; setelah dikonfirmasi, record laporan (dan opsional objek foto terkait di Storage) dihapus.
5. Jika status sudah berubah menjadi `'Diproses'` atau `'Selesai'`, tombol Edit dan Hapus tidak tersedia dan ditolak oleh RLS.

### 4.4 Alur Tindak Lanjut Laporan (`petugas`)
1. Petugas login dan melihat seluruh laporan masuk di **Beranda** (dapat memfilter status `Menunggu` / `Diproses` / `Selesai` atau mencari berdasarkan judul/lokasi).
2. Petugas membuka **Screen Detail Laporan & Tindak Lanjut**.
3. Pada panel tindak lanjut, Petugas memilih status baru (`'Menunggu'`, `'Diproses'`, atau `'Selesai'`) dan **wajib** menuliskan catatan tindak lanjut.
4. Petugas menekan **Simpan Tindak Lanjut**. Sistem memvalidasi bahwa catatan tindak lanjut tidak kosong, lalu memperbarui `status`, `follow_up_note` (catatan tindak lanjut), `handled_by`, dan timestamp pembaruan di Supabase.

---

## 5. Spesifikasi Fungsional per Screen (Minimal 5 Screen)

### Screen 1: Login & Register
- **Komponen Login:**
  - Input Email & Password (dengan toggle visibilitas password).
  - Tombol **Masuk** dengan loading indicator dan pesan error yang jelas (kredensial salah, jaringan error).
  - Tautan ke halaman **Daftar (Register)**.
- **Komponen Register:**
  - Input Nama Lengkap, Email, Password, Konfirmasi Password (opsional NIM/Identitas jika diperlukan di profil, minimal Nama + Email + Password).
  - Role akun baru otomatis ditetapkan `'pelapor'` (tidak ada dropdown pilihan role di UI).
  - Validasi format email, panjang password minimal (sesuai kebijakan Supabase Auth, min. 6 karakter), dan field wajib.

### Screen 2: Beranda (Daftar Laporan)
- **Header & Kontrol Pencarian/Filter:**
  - Search bar untuk mencari laporan berdasarkan kata kunci pada **judul** atau **teks lokasi gedung**.
  - Filter chip status: `Semua`, `Menunggu`, `Diproses`, `Selesai`.
  - Pull-to-refresh untuk memuat ulang data terbaru dari Supabase.
- **Daftar Laporan:**
  - Menampilkan kartu laporan berisi: thumbnail foto, judul, kategori, teks lokasi gedung, badge status berwarna (`Menunggu`, `Diproses`, `Selesai`), nama pelapor, dan tanggal/waktu laporan.
  - Empty state yang informatif jika tidak ada laporan atau hasil pencarian kosong.
- **Aksi Berbasis Role:**
  - Floating Action Button (FAB) / tombol **Buat Laporan** **hanya tampil untuk `'pelapor'`** dan disembunyikan untuk `'petugas'`.
- **Navigasi:**
  - Bottom Navigation Bar / navigasi utama antar tab sesuai role:
    - Untuk `'pelapor'`: **Beranda**, **Draft Lokal** (dengan badge jumlah draft bila > 0), **Profil / About**.
    - Untuk `'petugas'`: **Beranda**, **Profil / About** (tab Draft Lokal tidak perlu ditampilkan untuk Petugas karena Petugas tidak membuat laporan).

### Screen 3: Buat / Edit Laporan (Khusus Pelapor)
- **Mode Penggunaan:**
  - Mode **Buat Baru**
  - Mode **Edit Laporan Online** (untuk laporan milik sendiri yang berstatus `'Menunggu'`)
  - Mode **Edit Draft Lokal** (mengubah draft yang tersimpan di perangkat sebelum dikirim)
- **Field Input:**
  - **Foto Kerusakan (Wajib):** Tombol ambil foto dari **Kamera** (opsi utama) dan pilih dari **Galeri** via `image_picker`, disertai preview gambar dan opsi ganti foto.
  - **Judul Laporan (Wajib):** Teks singkat kerusakan (mis. *"AC Ruang Lab 2 Tidak Dingin"*).
  - **Kategori (Wajib):** Dropdown / pilihan tetap:
    1. `AC / Pendingin`
    2. `Proyektor / AV`
    3. `Listrik / Lampu`
    4. `Furnitur`
    5. `Plumbing / Air`
    6. `Lainnya`
  - **Lokasi Gedung / Ruangan (Wajib):** Teks lokasi spesifik (mis. *"Gedung B Lantai 2, Ruang B204"*).
  - **Koordinat GPS (Opsional / Otomatis):** Tombol/indikator pengambilan lokasi otomatis (`latitude`, `longitude`). Menampilkan status (*Mengambil GPS...*, koordinat didapat, atau *GPS tidak tersedia — gunakan teks lokasi*). Jika gagal/ditolak, form tetap valid dikirim dengan `latitude = null` dan `longitude = null`.
  - **Deskripsi Kerusakan (Wajib):** Penjelasan detail kondisi kerusakan.
- **Tombol Aksi:**
  - Pada mode Buat Baru / Edit Draft: tombol **Kirim Laporan** dan tombol **Simpan ke Draft Lokal**.
  - Pada mode Edit Laporan Online: tombol **Simpan Perubahan**.

### Screen 4: Detail Laporan & Tindak Lanjut
- **Informasi Laporan (Read-Only untuk semua role):**
  - Foto kerusakan ukuran penuh (dapat dilihat jelas, dengan placeholder/error handling jika gagal memuat).
  - Badge status (`Menunggu`, `Diproses`, `Selesai`) dan kategori kerusakan.
  - Judul laporan, deskripsi lengkap, nama pelapor, dan timestamp dibuat/diperbarui.
  - Lokasi teks gedung serta tampilan koordinat `latitude, longitude` (jika tidak `null`; jika `null`, tampilkan keterangan bahwa koordinat GPS tidak tersedia).
  - Bagian **Catatan Tindak Lanjut Petugas** (tampil jika sudah ada catatan/penanganan, termasuk nama petugas terakhir yang memperbarui dan waktu pembaruan jika tersedia).
- **Aksi Khusus Pelapor (Pemilik Laporan & Status `'Menunggu'`):**
  - Tombol **Edit Laporan** (membuka Screen Buat/Edit Laporan dalam mode edit).
  - Tombol **Hapus Laporan** (dengan dialog konfirmasi).
  - Kedua tombol **tidak ditampilkan** jika pengguna bukan pemilik laporan atau status sudah `'Diproses'`/`'Selesai'`.
- **Panel Tindak Lanjut Khusus Petugas:**
  - Dropdown / pilihan status baru: `Menunggu`, `Diproses`, `Selesai`.
  - Text field **Catatan Tindak Lanjut (Wajib diisi)**. Validasi form menolak penyimpanan jika kosong atau hanya spasi.
  - Tombol **Simpan Tindak Lanjut** dengan loading state dan feedback snackbar sukses/gagal.

### Screen 5: Daftar Draft Lokal & Profil / About
- **Bagian Daftar Draft Lokal (Khusus Pelapor; dapat berupa tab terpisah atau bagian yang terhubung jelas dalam navigasi):**
  - Menampilkan daftar draft yang disimpan oleh `user_id` yang sedang login (tidak menampilkan draft milik akun lain di perangkat yang sama).
  - Setiap item menampilkan preview thumbnail foto lokal (dengan fallback jika file lokal sudah terhapus oleh sistem/user), judul draft, kategori, lokasi, dan waktu disimpan.
  - Aksi pada tiap draft:
    - **Kirim:** Mengirim manual draft ke Supabase (upload foto ke Storage + insert ke tabel `reports`). Jika berhasil, hapus draft dari penyimpanan lokal dan refresh Beranda. Jika masih offline / gagal, tampilkan pesan error tanpa menghapus draft.
    - **Edit:** Membuka Screen Buat/Edit Laporan untuk memperbarui isi draft.
    - **Hapus:** Menghapus draft dari penyimpanan lokal setelah konfirmasi.
- **Bagian Profil & About:**
  - Menampilkan informasi akun yang sedang login: Nama, Email, dan Role (`Pelapor` atau `Petugas`).
  - Tombol **Logout** (dengan konfirmasi).
  - Bagian **About Aplikasi & Tim Pengembang**: deskripsi singkat SIGAP Kampus V1 serta daftar lengkap **NIM + Nama seluruh anggota kelompok**.

---

## 6. Aturan Bisnis & Validasi Data

1. **Status Laporan:**
   - Nilai yang sah hanya: `'Menunggu'`, `'Diproses'`, `'Selesai'`.
   - Setiap laporan baru yang dikirim ke Supabase otomatis berstatus `'Menunggu'`.
   - Petugas dapat mengubah status secara fleksibel di antara ketiga nilai tersebut, namun **catatan tindak lanjut wajib diisi** (non-empty after trim) setiap kali perubahan disimpan.
2. **Hak Edit & Hapus Pelapor:**
   - Pelapor hanya dapat mengedit dan menghapus laporan dengan `reporter_id == auth.uid()` **dan** `status == 'Menunggu'`.
   - Aturan ini wajib ditegakkan baik di UI Flutter maupun di **Supabase Row Level Security (RLS)** pada database.
3. **Kategori Kerusakan (Konstanta Tetap V1):**
   - Daftar nilai tetap di aplikasi Flutter:
     - `AC / Pendingin`
     - `Proyektor / AV`
     - `Listrik / Lampu`
     - `Furnitur`
     - `Plumbing / Air`
     - `Lainnya`
4. **Foto Kerusakan & Kompresi/Ukuran:**
   - Setiap laporan wajib memiliki 1 foto kerusakan (`image_picker` dengan `ImageSource.camera` sebagai opsi utama dan `ImageSource.gallery` sebagai opsi alternatif).
   - Disarankan mengatur batas resolusi/kompresi gambar wajar (mis. `imageQuality: 75`, `maxWidth: 1280`) saat picking agar upload cepat dan hemat kuota/storage.
5. **GPS Fallback:**
   - Pengambilan koordinat GPS dilakukan secara *best-effort* (dengan timeout singkat agar UX tidak macet).
   - `latitude` dan `longitude` bertipe nullable; jika gagal/ditolak, keduanya bernilai `null` dan laporan tetap sah dikirim dengan lokasi teks gedung.
6. **Isolasi Draft Lokal per Akun:**
   - Key penyimpanan lokal wajib menyertakan `user_id` pengguna yang login (contoh pola key: `local_drafts_<user_id>` pada `shared_preferences`, atau kolom `user_id` pada tabel `drafts` di `sqflite`).
   - Saat user berganti akun (logout lalu login dengan akun lain), draft akun sebelumnya tidak tampil dan tidak terhapus oleh akun baru.
   - Jika path foto lokal pada draft tidak ditemukan lagi saat hendak dikirim (misalnya file cache terhapus), aplikasi memberi peringatan jelas agar Pelapor memilih ulang foto sebelum mengirim.

---

## 7. Kebutuhan Non-Fungsional & Keamanan

1. **Keamanan Data (Supabase RLS):**
   - **Tabel `profiles`:** User terautentikasi dapat membaca profil miliknya (dan nama pelapor/petugas yang diperlukan untuk tampilan laporan); user tidak boleh mengubah kolom `role` miliknya sendiri melalui client API.
   - **Tabel `reports`:**
     - `SELECT`: Semua user terautentikasi (`pelapor` & `petugas`) dapat membaca semua laporan.
     - `INSERT`: Hanya user dengan role `'pelapor'` dengan `reporter_id = auth.uid()` dan `status = 'Menunggu'`.
     - `UPDATE` oleh `'pelapor'`: Hanya jika `reporter_id = auth.uid()` dan `status = 'Menunggu'` (serta tidak boleh mengubah `status` menjadi `'Diproses'`/`'Selesai'` atau mengisi tindak lanjut petugas).
     - `DELETE` oleh `'pelapor'`: Hanya jika `reporter_id = auth.uid()` dan `status = 'Menunggu'`.
     - `UPDATE` oleh `'petugas'`: Diperbolehkan mengubah `status`, `follow_up_note`, `handled_by`, dan `updated_at` untuk semua laporan, dengan `follow_up_note` tidak boleh kosong.
   - **Supabase Storage (Bucket foto laporan):** Hanya user terautentikasi yang dapat mengunggah foto ke folder/prefix miliknya (`auth.uid()`), dan foto dapat dibaca oleh seluruh user terautentikasi (atau public read bucket jika URL publik digunakan dengan aman).
2. **Keandalan & UX Offline:**
   - Operasi jaringan memiliki timeout dan error handling yang ramah pengguna (tidak crash saat tidak ada internet).
   - Perubahan status/kirim laporan menampilkan indikator loading untuk mencegah *double submit*.
3. **Arsitektur & Keterpeliharaan:**
   - State management menggunakan **Provider** dengan pemisahan layer yang rapi (models, services/repositories, providers, screens/widgets).

---

## 8. Rancangan Awal Model Data Konseptual

### 8.1 `profiles` (PostgreSQL / Supabase)
- `id` (UUID, PK, referensi `auth.users.id`)
- `full_name` (Text, wajib)
- `email` (Text, wajib)
- `role` (Text, enum/check `'pelapor'` | `'petugas'`, default `'pelapor'`)
- `created_at` (Timestamp)

### 8.2 `reports` (PostgreSQL / Supabase)
- `id` (UUID, PK)
- `reporter_id` (UUID, FK → `profiles.id`, wajib)
- `title` (Text, wajib)
- `description` (Text, wajib)
- `category` (Text, wajib — salah satu dari 6 kategori tetap)
- `location_text` (Text, wajib)
- `latitude` (Double Precision, nullable)
- `longitude` (Double Precision, nullable)
- `photo_url` (Text, wajib)
- `photo_path` (Text, opsional/disarankan untuk memudahkan hapus file di Storage saat laporan dihapus)
- `status` (Text, enum/check `'Menunggu'` | `'Diproses'` | `'Selesai'`, default `'Menunggu'`)
- `follow_up_note` (Text, nullable sampai ditindaklanjuti Petugas)
- `handled_by` (UUID, FK → `profiles.id`, nullable)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

### 8.3 `local_drafts` (Penyimpanan Lokal Perangkat — per `user_id`)
- `local_id` (String / UUID lokal)
- `user_id` (String UUID Supabase — pengikat kepemilikan draft)
- `title` (String)
- `description` (String)
- `category` (String)
- `location_text` (String)
- `latitude` (Double, nullable)
- `longitude` (Double, nullable)
- `local_photo_path` (String)
- `saved_at` (ISO-8601 DateTime String)

---

## 9. Kriteria Penerimaan (Acceptance Criteria) V1

1. **Autentikasi & Role:** User dapat mendaftar (otomatis menjadi `'pelapor'`) dan login. Akun yang diubah menjadi `'petugas'` di Supabase Dashboard otomatis mendapatkan tampilan dan hak akses Petugas saat login.
2. **Transparansi Beranda:** Baik Pelapor maupun Petugas melihat seluruh laporan masuk, dapat mencari berdasarkan judul/lokasi, dan memfilter berdasarkan `Semua`, `Menunggu`, `Diproses`, `Selesai`.
3. **Pembatasan Pembuatan Laporan:** Tombol Buat Laporan & menu Draft Lokal hanya muncul untuk `'pelapor'`, tidak muncul untuk `'petugas'`.
4. **Input Laporan Lengkap & Tangguh:** Pelapor dapat mengambil foto via Kamera maupun Galeri, memperoleh koordinat GPS otomatis, serta tetap berhasil mengirim laporan hanya dengan teks lokasi ketika GPS gagal/ditolak.
5. **Edit/Hapus Kondisional:** Pelapor dapat mengedit dan menghapus laporannya sendiri selama status masih `'Menunggu'`, dan akses tersebut tertutup otomatis (di UI maupun RLS) setelah status menjadi `'Diproses'` atau `'Selesai'`.
6. **Tindak Lanjut Petugas:** Petugas dapat mengubah status laporan ke `Menunggu`, `Diproses`, atau `Selesai`, dan form menolak penyimpanan apabila catatan tindak lanjut kosong.
7. **Draft Lokal Terisolasi & Manual Sync:** Pelapor dapat menyimpan laporan saat offline sebagai Draft Lokal, draft tidak terlihat oleh akun lain di perangkat yang sama, dan Pelapor dapat mengirimnya secara manual ketika kembali online hingga draft terhapus dari daftar lokal.
8. **Profil & About:** Layar Profil/About menampilkan data akun yang login, tombol Logout, serta daftar lengkap NIM + Nama seluruh anggota kelompok.
