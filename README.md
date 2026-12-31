# KosFinder

Aplikasi Android berbasis Flutter untuk mencari kos di sekitar kampus dan mempublikasikan listing kos oleh pemilik.

## Fitur Utama

### Pencari Kos (Tanpa Login)
- **Daftar Kos**: Menampilkan semua listing kos berupa kartu (nama, area, harga/bulan, status ketersediaan **Tersedia** / **Penuh**, dan jumlah kamar).
- **Pencarian Area**: Pencarian teks bebas berdasarkan area/alamat secara *case-insensitive*.
- **Filter Harga Maksimal**: Menyaring kos sesuai anggaran maksimal per bulan.
- **Filter Fasilitas**: Menyaring kos berdasarkan kombinasi fasilitas dengan logika **AND** (`Wi-Fi`, `AC`, `Kamar Mandi Dalam`, `Kasur`, `Lemari`, `Parkir Motor`).
- **Detail Kos & Kontak WhatsApp**: Menampilkan informasi lengkap kos, deskripsi, tombol salin nomor WhatsApp, serta tautan langsung `wa.me` untuk menghubungi pemilik.

### Pemilik Kos (Autentikasi Supabase)
- **Registrasi, Login & Logout**: Autentikasi berbasis email dan password melalui Supabase Auth dengan sesi yang dipertahankan.
- **Kelola Listing Kos**: Menambah, mengubah, dan menghapus listing kos milik sendiri (dilindungi Row Level Security / RLS di Supabase).
- **Ubah Cepat Jumlah Kamar**: Memperbarui ketersediaan kamar langsung dari halaman *Kos Saya* (set `0` otomatis berstatus **Penuh**).

## Cara Menjalankan

Aplikasi memerlukan **Supabase URL** dan **Anon Key** yang dikirim melalui `--dart-define`.
Jangan pernah menulis key asli, `service_role` key, atau password di dalam kode sumber.

```bash
# 1. Pasang dependensi
flutter pub get

# 2. Jalankan di emulator/device (debug) dengan nilai contoh palsu
flutter run \
  --dart-define=SUPABASE_URL=https://contoh-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJcontohPalsuTokenTidakAsli123

# 3. Build APK release (opsional)
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://contoh-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJcontohPalsuTokenTidakAsli123
```

> **Catatan:** Ganti nilai contoh palsu `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di atas
> dengan kredensial proyek Supabase Anda yang sebenarnya saat menjalankan atau membangun aplikasi.

### Menjalankan Analisis & Pengujian

```bash
flutter analyze
flutter test
```

## Batasan Versi 1

Sesuai ruang lingkup pada [docs/PRD.md](docs/PRD.md), fitur berikut **tidak** termasuk pada versi 1 (`v0.1.0`):

- Pembayaran online
- Chat dalam aplikasi
- Ulasan dan rating
- Rekomendasi berbasis AI
- Verifikasi identitas pemilik
- Upload foto kos (menggunakan ikon placeholder)
- Peta / integrasi maps
- Pagination daftar kos (seluruh listing ditampilkan dengan scroll biasa)

## Teknologi

| Komponen         | Teknologi |
|------------------|-----------|
| Framework        | Flutter   |
| State Management | Provider  |
| Backend & Auth   | Supabase  |

## Dokumentasi

- [Product Requirements Document (PRD)](docs/PRD.md)
- [Arsitektur Teknis](docs/ARCHITECTURE.md)
- [Daftar Task Pengembangan](docs/TASKS.md)
