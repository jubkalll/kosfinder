# TASKS — KosFinder v1

> Setiap slice menghasilkan aplikasi yang bisa dijalankan (`flutter run`).
> Status: `[ ]` = belum · `[~]` = sedang dikerjakan · `[x]` = selesai.

---

## Slice 1 — Daftar & Detail Kos

Tujuan: pencari dapat melihat semua kos dan membuka detail dengan tombol WhatsApp.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|----|--------|-----------|------------------------|-------------|--------|
| T01 | Inisialisasi proyek Flutter, Supabase, Provider; routing dasar | — | `pubspec.yaml`, `lib/main.dart`, `lib/app.dart`, `lib/core/supabase_config.dart` | `flutter analyze` bersih; app menampilkan scaffold kosong tanpa crash | `[ ]` |
| T02 | Model data `Kos` (fromJson / toJson) | — | `lib/data/models/kos.dart` | Unit test: round-trip JSON ↔ objek `Kos` benar; `flutter test` lulus | `[ ]` |
| T03 | Repository: ambil semua kos dari Supabase | US01 (AC1-AC3) | `lib/data/repositories/kos_repository.dart` | Unit/widget test: panggil `fetchAll`, data kembali atau throw saat offline | `[ ]` |
| T04 | Provider: state daftar kos (loading, data, error) | US01 (AC1-AC3) | `lib/providers/kos_provider.dart` | Widget test: provider emit state loading → data/error dengan benar | `[ ]` |
| T05 | HomeScreen: tampilkan daftar kos dalam kartu (nama, area, harga, kamar/\"Penuh\", ikon placeholder) + empty state + error & coba lagi | US01 (AC1-AC3) | `lib/screens/home_screen.dart` | Widget test: kartu tampil dengan data benar; pesan \"Belum ada kos tersedia\" saat kosong; pesan error + tombol coba lagi saat gagal; `flutter run` → daftar kos muncul | `[ ]` |
| T06 | KosDetailScreen: tampilkan semua info kos, jumlah_kamar 0 → \"Penuh\", nomor WhatsApp, tombol salin, link wa.me | US05 (AC1-AC2) | `lib/screens/kos_detail_screen.dart` | Widget test: semua field tampil; label \"Penuh\" saat kamar 0; tombol salin & link wa.me ada; `flutter run` → tap kartu → detail terbuka | `[ ]` |
| T07 | Halaman About: tampilkan NIM & nama | — | `lib/screens/about_screen.dart` | `flutter run` → navigasi ke About → teks "2415051051 — Juberta Kalvarisman Waruwu" tampil | `[ ]` |

---

## Slice 2 — Pencarian & Filter

Tujuan: pencari dapat mencari berdasarkan area, menyaring harga maksimal, dan menyaring fasilitas.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|----|--------|-----------|------------------------|-------------|--------|
| T08 | Pencarian area (teks bebas, case-insensitive) di HomeScreen | US02 (AC1-AC2) | `lib/providers/kos_provider.dart`, `lib/screens/home_screen.dart`, `lib/data/repositories/kos_repository.dart` | Widget test: ketik "singaraja" → kos area Singaraja muncul; keyword tidak cocok → "Tidak ada kos ditemukan"; `flutter run` → search bar berfungsi | `[ ]` |
| T09 | Filter harga maksimal | US03 (AC1-AC2) | `lib/providers/kos_provider.dart`, `lib/screens/home_screen.dart`, `lib/data/repositories/kos_repository.dart` | Widget test: set maks 1.000.000 → hanya kos ≤ harga itu tampil; tidak ada hasil → pesan kosong; `flutter run` → filter harga bekerja | `[ ]` |
| T10 | Filter fasilitas (multi-select, logika AND) | US04 (AC1-AC2) | `lib/providers/kos_provider.dart`, `lib/screens/home_screen.dart`, `lib/data/repositories/kos_repository.dart` | Widget test: pilih Wi-Fi + AC → hanya kos dengan keduanya tampil; tidak ada hasil → pesan kosong; `flutter run` → filter fasilitas bekerja | `[ ]` |

---

## Slice 3 — Login Pemilik

Tujuan: pemilik dapat mendaftar, masuk, dan keluar; sesi dipertahankan.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|----|--------|-----------|------------------------|-------------|--------|
| T11 | AuthRepository: register, login, logout, cek session | US06 (AC1-AC2), US07 (AC1-AC3) | `lib/data/repositories/auth_repository.dart` | Unit test: register email baru sukses; email duplikat → error; login benar → session; login salah → error; logout → session null | `[ ]` |
| T12 | AuthProvider: state autentikasi (guest / authenticated) | US07 (AC1-AC3) | `lib/providers/auth_provider.dart` | Widget test: login → state authenticated; logout → state guest | `[ ]` |
| T13 | RegisterScreen: form email + password, validasi (≥ 6 karakter), error handling | US06 (AC1-AC2) | `lib/screens/register_screen.dart` | Widget test: submit valid → navigasi; email duplikat → pesan error; `flutter run` → registrasi berhasil | `[ ]` |
| T14 | LoginScreen: form email + password, error handling, navigasi ke MyKosScreen setelah login | US07 (AC1-AC2) | `lib/screens/login_screen.dart` | Widget test: login valid → navigasi ke MyKosScreen; password salah → pesan error; `flutter run` → login berhasil | `[ ]` |
| T15 | Logout: tombol di app bar / profil, sesi berakhir, kembali ke HomeScreen | US07 (AC3) | `lib/screens/my_kos_screen.dart`, `lib/app.dart` | Widget test: tap logout → kembali ke HomeScreen sebagai guest; `flutter run` → logout berfungsi | `[ ]` |

---

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri

Tujuan: pemilik dapat CRUD listing kos miliknya; RLS memastikan tidak bisa mengubah listing orang lain.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|----|--------|-----------|------------------------|-------------|--------|
| T16 | KosRepository: insert, update, delete kos + fetch kos by owner | US08 (AC1-AC3), US09 (AC1-AC2), US10 (AC1-AC2) | `lib/data/repositories/kos_repository.dart` | Unit test: insert → data tersimpan; update → data berubah; delete → data hilang; operasi listing milik owner lain → RLS tolak | `[ ]` |
| T17 | MyKosScreen: daftar kos milik pemilik yang login; tombol tambah, edit, hapus | US08, US09, US10 | `lib/screens/my_kos_screen.dart`, `lib/providers/kos_provider.dart` | Widget test: daftar listing pemilik tampil; tombol tambah, edit, hapus ada; `flutter run` → navigasi dari login ke MyKosScreen → daftar muncul | `[ ]` |
| T18 | KosFormScreen (tambah): semua field wajib, validasi inline, simpan dengan owner_id, error saat offline | US08 (AC1-AC3) | `lib/screens/kos_form_screen.dart` | Widget test: submit lengkap → tersimpan; field kosong → validasi inline; `flutter run` → tambah kos → muncul di daftar & HomeScreen | `[ ]` |
| T19 | KosFormScreen (edit): pre-fill data, simpan perubahan | US09 (AC1-AC2) | `lib/screens/kos_form_screen.dart` | Widget test: form terisi data lama; submit → data berubah; `flutter run` → edit kos → perubahan terlihat | `[ ]` |
| T20 | Hapus kos: konfirmasi dialog, hapus dari database | US10 (AC1-AC2) | `lib/screens/my_kos_screen.dart`, `lib/providers/kos_provider.dart` | Widget test: tap hapus → dialog konfirmasi; konfirmasi → kos hilang dari daftar; `flutter run` → hapus kos berfungsi | `[ ]` |

---

## Slice 5 (Bonus) — Ketersediaan Kamar

Tujuan: pemilik dapat memperbarui jumlah kamar tersedia kapan saja; pencari melihat status terbaru.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|----|--------|-----------|------------------------|-------------|--------|
| T21 | UI cepat ubah jumlah kamar di MyKosScreen (tanpa buka form lengkap) | US09 (AC1), US05 (AC2) | `lib/screens/my_kos_screen.dart`, `lib/providers/kos_provider.dart`, `lib/data/repositories/kos_repository.dart` | Widget test: tap +/- atau input → jumlah kamar berubah; set ke 0 → label "Penuh" di HomeScreen & detail; `flutter run` → update kamar instan | `[ ]` |
| T22 | Indikator visual "Penuh" / "Tersedia" di kartu HomeScreen | US01 (AC1), US05 (AC2) | `lib/screens/home_screen.dart` | Widget test: kamar 0 → badge "Penuh" merah; kamar > 0 → badge "Tersedia" hijau; `flutter run` → badge tampil dengan benar | `[ ]` |
