import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository untuk mengelola autentikasi pemilik kos melalui Supabase Auth.
class AuthRepository {
  final SupabaseClient? _client;

  AuthRepository({SupabaseClient? client}) : _client = client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Sesi autentikasi yang sedang aktif, atau `null` jika belum login.
  Session? get currentSession => _supabase.auth.currentSession;

  /// Pengguna yang sedang login, atau `null` jika belum login.
  User? get currentUser => _supabase.auth.currentUser;

  /// Stream perubahan status autentikasi dari Supabase.
  Stream<AuthState> get onAuthStateChange => _supabase.auth.onAuthStateChange;

  /// Mendaftarkan akun pemilik baru dengan [email] dan [password].
  ///
  /// Melempar [AuthException] jika email sudah terdaftar atau terjadi kegagalan.
  Future<AuthResponse> register({
    required String email,
    required String password,
  }) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
    );

    // Saat konfirmasi email aktif di Supabase, email duplikat dapat
    // mengembalikan user dengan identities kosong tanpa melempar error.
    final identities = response.user?.identities;
    if (response.user != null && identities != null && identities.isEmpty) {
      throw const AuthException('Email sudah terdaftar');
    }

    return response;
  }

  /// Masuk ke akun pemilik dengan [email] dan [password].
  ///
  /// Melempar [AuthException] jika kredensial salah atau terjadi kegagalan.
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Mengakhiri sesi pemilik yang sedang aktif.
  Future<void> logout() async {
    await _supabase.auth.signOut();
  }
}
