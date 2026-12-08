import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repositories/auth_repository.dart';

/// Status autentikasi pengguna pada aplikasi KosFinder.
enum AuthStatus { guest, authenticated }

/// Provider state autentikasi pemilik kos (US06, US07).
class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;

  Session? _session;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider({
    AuthRepository? repository,
    bool listenAuthChanges = true,
  }) : _repository = repository ?? AuthRepository() {
    _session = _repository.currentSession;
    if (listenAuthChanges) {
      _authSubscription = _repository.onAuthStateChange.listen((authState) {
        _session = authState.session;
        notifyListeners();
      });
    }
  }

  /// Status autentikasi saat ini (`guest` atau `authenticated`).
  AuthStatus get status =>
      _session != null ? AuthStatus.authenticated : AuthStatus.guest;

  /// Apakah pengguna sedang login sebagai pemilik.
  bool get isAuthenticated => _session != null;

  /// Apakah pengguna berada dalam mode tamu (belum login).
  bool get isGuest => _session == null;

  /// Sesi autentikasi yang sedang aktif, atau `null` jika guest.
  Session? get session => _session;

  /// Data pengguna yang sedang login, atau `null` jika guest.
  User? get user => _session?.user ?? _repository.currentUser;

  /// Apakah proses autentikasi (register/login/logout) sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir, bernilai `null` jika tidak ada error.
  String? get errorMessage => _errorMessage;

  /// Menghapus pesan error yang sedang tampil.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Mendaftarkan akun pemilik baru dengan [email] dan [password].
  ///
  /// Mengembalikan `true` jika berhasil, atau `false` jika gagal dengan
  /// mengisi [errorMessage].
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.register(
        email: email,
        password: password,
      );
      _session = response.session ?? _repository.currentSession;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapRegisterError(e);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mendaftar. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk ke akun pemilik dengan [email] dan [password].
  ///
  /// Mengembalikan `true` jika berhasil, atau `false` jika gagal dengan
  /// mengisi [errorMessage].
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.login(
        email: email,
        password: password,
      );
      _session = response.session ?? _repository.currentSession;
      return true;
    } on AuthException catch (e) {
      _errorMessage = _mapLoginError(e);
      return false;
    } catch (_) {
      _errorMessage = 'Gagal masuk. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengakhiri sesi pemilik dan mengembalikan status ke `guest`.
  Future<void> logout() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.logout();
      _session = null;
    } catch (_) {
      _errorMessage = 'Gagal keluar. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _mapRegisterError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final message = error.message.toLowerCase();
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        message.contains('already registered') ||
        message.contains('sudah terdaftar')) {
      return 'Email sudah terdaftar';
    }
    return error.message.isNotEmpty
        ? error.message
        : 'Gagal mendaftar. Silakan coba lagi.';
  }

  String _mapLoginError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final message = error.message.toLowerCase();
    if (code == 'invalid_credentials' ||
        message.contains('invalid login credentials')) {
      return 'Email atau password salah';
    }
    return error.message.isNotEmpty
        ? error.message
        : 'Gagal masuk. Silakan coba lagi.';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
