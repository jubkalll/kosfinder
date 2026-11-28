# KosFinder

Aplikasi Android untuk mencari dan mempublikasikan kos.

## Cara Menjalankan

Aplikasi memerlukan **Supabase URL** dan **Anon Key** yang dikirim melalui `--dart-define`.
Jangan pernah menulis key asli di kode sumber.

```bash
# Debug
flutter run \
  --dart-define=SUPABASE_URL=https://contoh-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJcontohPalsuTokenTidakAsli123

# Build APK release
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://contoh-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJcontohPalsuTokenTidakAsli123
```

> **Catatan:** Ganti nilai `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di atas
> dengan kredensial Supabase proyek Anda yang sebenarnya.

## Teknologi

| Komponen           | Teknologi        |
|--------------------|------------------|
| Framework          | Flutter          |
| State Management   | Provider         |
| Backend & Auth     | Supabase         |

## Getting Started

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Flutter documentation](https://docs.flutter.dev/)
