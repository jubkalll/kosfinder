# AGENTS.md — Aturan Kerja Agen AI

## Konteks Proyek

KosFinder adalah aplikasi Android untuk mencari dan mempublikasikan kos.
Dokumen acuan yang **wajib dibaca** sebelum mengerjakan task:

- [`docs/PRD.md`](docs/PRD.md) — Product Requirements Document (fitur, user story, acceptance criteria)
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Arsitektur teknis dan struktur folder
- [`docs/TASKS.md`](docs/TASKS.md) — Daftar task pengembangan

## Cara Kerja

1. **Satu task per permintaan.** Jangan menggabungkan beberapa task dalam satu siklus kerja.
2. **Jangan mengubah file di luar scope task** yang sedang dikerjakan.
3. **Rencanakan dulu untuk perubahan besar.** Jelaskan pendekatan dan file yang akan diubah sebelum mulai menulis kode.
4. **Pilih solusi paling sederhana** yang memenuhi acceptance criteria.
5. **Jangan menambah package/dependency tanpa persetujuan saya.** Tanyakan dulu beserta alasannya.

## Teknologi

| Komponen | Teknologi |
|----------|-----------|
| Framework | Flutter |
| State Management | Provider |
| Backend & Auth | Supabase |

## Keamanan

- **Tidak ada key atau password di kode sumber.** Gunakan file environment / konfigurasi yang ada di `.gitignore`.
- **`service_role` key tidak pernah dipakai di aplikasi klien** — hanya `anon` key yang boleh digunakan.
- **Hak akses ditegakkan dengan Row Level Security (RLS) di Supabase.** Jangan bypass RLS; semua aturan otorisasi harus berjalan di sisi database.

## Git

- **Satu task = satu commit.**
- **Pesan commit menyebut ID task**, contoh: `feat: implementasi daftar kos (T-03)`.

## Definition of Done

Sebuah task dianggap selesai jika:

1. `flutter analyze` — **bersih**, tidak ada warning atau error.
2. `flutter test` — **semua test lulus**.
3. Aplikasi **dijalankan di device/emulator** dan fitur berfungsi sesuai acceptance criteria.
4. **Laporkan apa yang belum diuji** (edge case, skenario yang tidak bisa diotomasi, dll.).

## Informasi Pemilik

Tampilkan informasi berikut di **halaman About** aplikasi:

> **2415051051 — Juberta Kalvarisman Waruwu**
