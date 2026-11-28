# ARCHITECTURE — KosFinder v1

## 1. Pola Arsitektur

```
Screen (UI) → Provider (state) → Repository (data) → Supabase (backend)
```

| Lapisan | Tanggung Jawab | Story |
|---------|---------------|-------|
| **Screen** | Menampilkan UI, menerima input, mendengarkan Provider | US01–US10 |
| **Provider** (ChangeNotifier) | Menyimpan state, memanggil Repository, memberi tahu Screen | US01–US10 |
| **Repository** | Abstraksi akses data; memanggil Supabase client | US01–US10 |
| **Supabase** | Auth (email+password), database PostgreSQL, RLS | US06–US10 (auth), US01–US05 (query) |

## 2. Struktur Folder

```
lib/
├── main.dart                     # Entry point, inisialisasi Supabase, Provider
├── app.dart                      # MaterialApp, route table
├── core/
│   └── supabase_config.dart      # Baca URL & anon key dari --dart-define
├── data/
│   ├── repositories/
│   │   ├── auth_repository.dart  # Register, login, logout, session
│   │   └── kos_repository.dart   # CRUD + query kos
│   └── models/
│       └── kos.dart              # Model data Kos (fromJson / toJson)
├── providers/
│   ├── auth_provider.dart        # State autentikasi
│   └── kos_provider.dart         # State daftar kos, filter, CRUD
└── screens/
    ├── home_screen.dart           # Daftar kos + search + filter
    ├── kos_detail_screen.dart     # Detail kos + tombol WhatsApp
    ├── login_screen.dart          # Form login
    ├── register_screen.dart       # Form registrasi
    ├── kos_form_screen.dart       # Tambah / edit kos (shared)
    ├── my_kos_screen.dart         # Daftar kos milik pemilik
    └── about_screen.dart          # Info NIM & nama
```

## 3. Daftar Layar & Navigasi

```
HomeScreen ──tap kartu──→ KosDetailScreen
     │                         │
     │                         └── tombol WhatsApp (wa.me external)
     │
     └── AppBar menu ──→ LoginScreen ←→ RegisterScreen
                              │
                         (setelah login)
                              ↓
                         MyKosScreen ──→ KosFormScreen (tambah/edit)
                              │
                              └── AppBar ──→ AboutScreen
                              └── Logout → kembali ke HomeScreen
```

| Layar | Akses | Story |
|-------|-------|-------|
| HomeScreen | Semua | US01, US02, US03, US04 |
| KosDetailScreen | Semua | US05 |
| LoginScreen | Guest | US07 |
| RegisterScreen | Guest | US06 |
| MyKosScreen | Pemilik (auth) | US08, US09, US10 |
| KosFormScreen | Pemilik (auth) | US08, US09 |
| AboutScreen | Semua | — |

## 4. Database

### Tabel `kos`

| Kolom | Tipe | Constraint | Keterangan |
|-------|------|-----------|------------|
| `id` | `uuid` | PK, `gen_random_uuid()` | ID unik |
| `owner_id` | `uuid` | NOT NULL, FK → `auth.users(id)` | Pemilik listing |
| `nama` | `text` | NOT NULL | Nama kos |
| `area` | `text` | NOT NULL | Area / alamat |
| `harga` | `integer` | NOT NULL, `>= 0` | Harga per bulan (Rupiah) |
| `jumlah_kamar` | `integer` | NOT NULL, `>= 0` | Kamar tersedia; 0 = Penuh |
| `fasilitas` | `text[]` | NOT NULL, default `'{}'` | Subset dari daftar tetap |
| `deskripsi` | `text` | default `''` | Deskripsi singkat |
| `no_whatsapp` | `text` | NOT NULL | Nomor WA pemilik |
| `created_at` | `timestamptz` | default `now()` | Waktu dibuat |
| `updated_at` | `timestamptz` | default `now()` | Waktu diubah |

### Aturan Akses (RLS)

| Operasi | Siapa | Kondisi | Story |
|---------|-------|---------|-------|
| **SELECT** | Semua (anon + auth) | Tanpa syarat | US01–US05 |
| **INSERT** | Pemilik (auth) | `auth.uid() = owner_id` | US08 |
| **UPDATE** | Pemilik (auth) | `auth.uid() = owner_id` | US09 |
| **DELETE** | Pemilik (auth) | `auth.uid() = owner_id` | US10 |

## 5. Konfigurasi

URL dan anon key Supabase dikirim saat build via `--dart-define`, **bukan** ditulis di kode sumber:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

Dibaca di `core/supabase_config.dart`:

```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

## 6. Rilis

```bash
# Build APK
flutter build apk --release \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=...

# Upload ke GitHub Release dengan tag versi (contoh: v1.0.0)
gh release create v1.0.0 build/app/outputs/flutter-apk/app-release.apk
```

## 7. Package & Alasan

| Package | Alasan | Story |
|---------|--------|-------|
| `supabase_flutter` | Client Supabase (auth + database) | US01–US10 |
| `provider` | State management (ChangeNotifier) | US01–US10 |
| `url_launcher` | Buka link `wa.me` untuk menghubungi pemilik | US05 |
