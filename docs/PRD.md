# PRD — KosFinder v1

## 1. Masalah & Tujuan

**Masalah:** Informasi kos tersebar di media sosial, grup WhatsApp, dan dari mulut ke mulut. Pencari sulit membandingkan harga dan fasilitas; pemilik kesulitan memperbarui ketersediaan kamar.

**Tujuan yang dapat diukur:**

- T1: Pencari dapat menemukan kos relevan (berdasarkan area, harga, fasilitas) dalam ≤ 3 langkah dari layar utama.
- T2: Pemilik dapat memperbarui ketersediaan kamar kapan saja tanpa perantara.
- T3: 100 % listing aktif menampilkan nomor WhatsApp yang dapat langsung dihubungi pencari.

## 2. Pengguna

| Peran | Autentikasi | Deskripsi |
|---|---|---|
| **Pencari** | Tanpa login | Mahasiswa / masyarakat yang mencari kos di sekitar kampus |
| **Pemilik** | Email + password (Supabase Auth) | Pemilik kos yang mempublikasikan & mengelola listing |

## 3. Scope Versi 1

**Masuk:** Daftar kos · Pencarian area (teks bebas, case-insensitive) · Filter harga maksimal · Filter fasilitas (AND, dari daftar tetap: Wi-Fi, AC, Kamar Mandi Dalam, Kasur, Lemari, Parkir Motor) · Detail kos dengan placeholder foto · Nomor WhatsApp + tombol salin / link `wa.me` · Registrasi & login pemilik · CRUD listing milik sendiri · Ketersediaan kamar (integer; 0 = "Penuh") · 1 tabel utama `kos` (1 baris = 1 listing/tipe kamar) · Nomor WhatsApp disimpan per listing · Logout pemilik · Tanpa pagination (semua listing ditampilkan dengan scroll biasa).

**TIDAK masuk:** Pembayaran online · Chat dalam aplikasi · Ulasan & rating · Rekomendasi AI · Verifikasi identitas pemilik · Upload foto · Peta/maps.

## 4. Non-Functional Requirements

| Aspek | Kriteria (testable) |
|---|---|
| **Keamanan** | Supabase RLS memastikan pemilik hanya bisa CUD listing dengan `owner_id` miliknya; endpoint query kos bersifat read-only tanpa auth |
| **Keandalan** | Jika koneksi gagal, aplikasi menampilkan pesan error yang jelas dan tombol coba lagi; tidak ada data hilang/rusak |
| **Kemudahan pakai** | Pencari menemukan kos relevan dalam ≤ 3 tap dari layar utama; form pemilik menampilkan validasi inline sebelum submit |
| **Performa** | Daftar kos (≤ 100 listing) dimuat dalam < 3 detik pada koneksi 3G |
| **Privasi** | Nomor WhatsApp hanya ditampilkan di halaman detail kos; password tidak pernah disimpan/ditransmisikan dalam plaintext (ditangani Supabase Auth) |

## 5–6. User Stories & Acceptance Criteria

### US01 — Melihat daftar kos
> Sebagai **pencari**, saya ingin **melihat daftar semua kos**, agar **saya tahu pilihan kos yang tersedia**.

- **US01-AC1:** Given kos tersedia di database · When pencari membuka halaman utama · Then daftar kos ditampilkan berupa kartu (nama, area, harga/bulan, jumlah kamar tersedia atau "Penuh", ikon placeholder).
- **US01-AC2:** Given **tidak ada** kos di database · When pencari membuka halaman utama · Then ditampilkan pesan "Belum ada kos tersedia".
- **US01-AC3:** Given koneksi internet **terputus** · When pencari membuka halaman utama · Then ditampilkan pesan error dan tombol "Coba Lagi".

### US02 — Mencari kos berdasarkan area
> Sebagai **pencari**, saya ingin **mencari kos dengan kata kunci area/alamat**, agar **saya menemukan kos di lokasi yang saya inginkan**.

- **US02-AC1:** Given kos dengan area "Singaraja" ada · When pencari mengetik "singaraja" · Then kos tersebut muncul (case-insensitive).
- **US02-AC2:** Given tidak ada kos yang cocok · When pencari mengetik kata kunci · Then ditampilkan pesan "Tidak ada kos ditemukan".

### US03 — Menyaring kos berdasarkan harga maksimal
> Sebagai **pencari**, saya ingin **menyaring kos berdasarkan harga maksimal per bulan**, agar **saya hanya melihat kos sesuai anggaran**.

- **US03-AC1:** Given kos dengan harga Rp800.000 dan Rp1.500.000 ada · When pencari menyetel maks Rp1.000.000 · Then hanya kos Rp800.000 yang tampil.
- **US03-AC2:** Given tidak ada kos di bawah harga yang diinput · When pencari submit filter · Then ditampilkan pesan "Tidak ada kos ditemukan".

### US04 — Menyaring kos berdasarkan fasilitas
> Sebagai **pencari**, saya ingin **menyaring kos berdasarkan fasilitas tertentu**, agar **saya mendapat kos dengan fasilitas yang saya butuhkan**.

- **US04-AC1:** Given kos A punya [Wi-Fi, AC] dan kos B punya [Wi-Fi] · When pencari memilih Wi-Fi + AC · Then hanya kos A yang tampil (logika AND).
- **US04-AC2:** Given tidak ada kos dengan kombinasi fasilitas yang dipilih · When pencari submit filter · Then ditampilkan pesan "Tidak ada kos ditemukan".

### US05 — Melihat detail kos & menghubungi pemilik
> Sebagai **pencari**, saya ingin **melihat detail lengkap kos dan nomor WhatsApp pemilik**, agar **saya bisa menilai dan langsung menghubungi pemilik**.

- **US05-AC1:** Given pencari menekan kartu kos · When halaman detail terbuka · Then ditampilkan: ikon placeholder, nama, area/alamat, harga/bulan, jumlah kamar/"Penuh", fasilitas, deskripsi, nomor WhatsApp, tombol salin nomor, dan link `wa.me`.
- **US05-AC2:** Given `jumlah_kamar = 0` · When halaman detail terbuka · Then status ditampilkan sebagai **"Penuh"** (bukan angka 0).

### US06 — Mendaftar sebagai pemilik
> Sebagai **calon pemilik**, saya ingin **mendaftar dengan email dan password**, agar **saya bisa mengelola listing kos saya**.

- **US06-AC1:** Given email belum terdaftar · When calon pemilik submit email + password valid (≥ 6 karakter) · Then akun berhasil dibuat dan pemilik masuk otomatis.
- **US06-AC2:** Given email **sudah terdaftar** · When calon pemilik submit · Then ditampilkan pesan "Email sudah terdaftar".

### US07 — Masuk sebagai pemilik
> Sebagai **pemilik**, saya ingin **masuk ke akun saya**, agar **saya bisa mengelola listing kos saya**.

- **US07-AC1:** Given email dan password benar · When pemilik submit login · Then pemilik masuk dan diarahkan ke halaman daftar kos miliknya.
- **US07-AC2:** Given password **salah** · When pemilik submit login · Then ditampilkan pesan "Email atau password salah".
- **US07-AC3:** Given pemilik sudah login · When pemilik menekan tombol Logout (di halaman profil/akun atau app bar) · Then sesi berakhir dan pemilik kembali ke halaman utama pencari.

### US08 — Menambah listing kos
> Sebagai **pemilik**, saya ingin **menambah listing kos baru**, agar **pencari dapat menemukan kos saya**.

- **US08-AC1:** Given pemilik sudah login · When pemilik mengisi semua field wajib (nama, area, harga, jumlah kamar, fasilitas, no. WhatsApp — format teks bebas seperti 08xxx atau 628xxx) dan submit · Then listing tersimpan dengan `owner_id` = pemilik tersebut dan muncul di daftar.
- **US08-AC2:** Given pemilik mengosongkan field wajib · When pemilik submit · Then form menampilkan validasi inline dan data **tidak** tersimpan.
- **US08-AC3:** Given koneksi **terputus** saat submit · When pemilik menekan simpan · Then ditampilkan pesan error; data tidak hilang dari form.

### US09 — Mengubah listing kos miliknya
> Sebagai **pemilik**, saya ingin **mengubah data listing kos milik saya**, agar **informasi kos selalu terbaru**.

- **US09-AC1:** Given pemilik sudah login · When pemilik mengedit listing miliknya dan submit · Then perubahan tersimpan dan langsung terlihat di daftar.
- **US09-AC2:** Given pemilik mencoba mengubah listing **milik pemilik lain** (via API/manipulasi) · When request dikirim · Then Supabase RLS menolak; perubahan **tidak** tersimpan.

### US10 — Menghapus listing kos miliknya
> Sebagai **pemilik**, saya ingin **menghapus listing kos milik saya**, agar **kos yang sudah tidak tersedia tidak tampil lagi**.

- **US10-AC1:** Given pemilik sudah login · When pemilik menekan hapus pada listing miliknya dan mengonfirmasi · Then listing terhapus dan tidak muncul lagi di daftar.  
- **US10-AC2:** Given pemilik mencoba menghapus listing **milik pemilik lain** (via API/manipulasi) · When request dikirim · Then Supabase RLS menolak; listing **tidak** terhapus.

