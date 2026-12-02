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
}
