import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Repository untuk mengakses data kos di Supabase.
class KosRepository {
  final SupabaseClient? _client;

  KosRepository({this._client});

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Mengambil semua listing kos dari Supabase, diurutkan dari yang terbaru.
  ///
  /// Mengembalikan list kosong jika belum ada data. Melempar exception jika
  /// terjadi kegagalan jaringan atau respons error dari Supabase.
  Future<List<Kos>> fetchAll() async {
    final rows = await _supabase
        .from('kos')
        .select()
        .order('created_at', ascending: false);

    return rows.map(Kos.fromJson).toList();
  }

  /// Mengambil daftar kos milik pemilik dengan [ownerId], diurutkan dari yang terbaru.
  ///
  /// Mengembalikan list kosong jika pemilik belum memiliki listing.
  Future<List<Kos>> fetchByOwner(String ownerId) async {
    final rows = await _supabase
        .from('kos')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return rows.map(Kos.fromJson).toList();
  }

  /// Menyimpan listing kos baru ke Supabase dan mengembalikan data hasil insert.
  ///
  /// Melempar [PostgrestException] jika ditolak RLS atau terjadi error database.
  Future<Kos> insert(Kos kos) async {
    final row = await _supabase
        .from('kos')
        .insert(kos.toJson())
        .select()
        .single();

    return Kos.fromJson(row);
  }

  /// Memperbarui data listing kos yang sudah ada berdasarkan [Kos.id].
  ///
  /// Menggunakan `.select().single()` agar penolakan RLS (0 baris terubah)
  /// juga melempar [PostgrestException].
  Future<Kos> update(Kos kos) async {
    final payload = {
      ...kos.toJson(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final row = await _supabase
        .from('kos')
        .update(payload)
        .eq('id', kos.id)
        .select()
        .single();

    return Kos.fromJson(row);
  }

  /// Memperbarui hanya `jumlah_kamar` pada listing kos dengan [id].
  ///
  /// Melempar [ArgumentError] jika [jumlahKamar] bernilai negatif, dan
  /// [PostgrestException] jika ditolak RLS atau terjadi error database.
  Future<Kos> updateJumlahKamar(String id, int jumlahKamar) async {
    if (jumlahKamar < 0) {
      throw ArgumentError.value(
        jumlahKamar,
        'jumlahKamar',
        'Jumlah kamar tidak boleh negatif',
      );
    }

    final row = await _supabase
        .from('kos')
        .update({
          'jumlah_kamar': jumlahKamar,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();

    return Kos.fromJson(row);
  }

  /// Menghapus listing kos berdasarkan [id].
  ///
  /// Menggunakan `.select().single()` agar penolakan RLS (0 baris terhapus)
  /// melempar [PostgrestException].
  Future<void> delete(String id) async {
    await _supabase
        .from('kos')
        .delete()
        .eq('id', id)
        .select()
        .single();
  }
}
