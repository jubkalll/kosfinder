import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/repositories/auth_repository.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Session _dummySession({String email = 'pemilik@example.com'}) {
  return Session(
    accessToken: 'dummy-access-token',
    tokenType: 'bearer',
    user: User(
      id: 'user-1',
      appMetadata: const {'provider': 'email'},
      userMetadata: const {},
      aud: 'authenticated',
      email: email,
      createdAt: '2026-01-01T00:00:00.000Z',
    ),
  );
}

class _FakeAuthRepository extends AuthRepository {
  Session? _session;
  Future<AuthResponse> Function(String email, String password)? onRegister;
  Future<AuthResponse> Function(String email, String password)? onLogin;
  Future<void> Function()? onLogout;

  @override
  Session? get currentSession => _session;

  @override
  User? get currentUser => _session?.user;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();

  @override
  Future<AuthResponse> register({
    required String email,
    required String password,
  }) async {
    if (onRegister != null) {
      final response = await onRegister!(email, password);
      _session = response.session;
      return response;
    }
    _session = _dummySession(email: email);
    return AuthResponse(session: _session, user: _session!.user);
  }

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    if (onLogin != null) {
      final response = await onLogin!(email, password);
      _session = response.session;
      return response;
    }
    _session = _dummySession(email: email);
    return AuthResponse(session: _session, user: _session!.user);
  }

  @override
  Future<void> logout() async {
    if (onLogout != null) {
      await onLogout!();
    }
    _session = null;
  }
}

void main() {
  group('AuthProvider', () {
    test('state awal adalah guest saat belum ada session', () {
      final repo = _FakeAuthRepository();
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      expect(provider.status, AuthStatus.guest);
      expect(provider.isGuest, isTrue);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.session, isNull);
      expect(provider.errorMessage, isNull);
    });

    test('login berhasil mengubah state menjadi authenticated (US07-AC1)',
        () async {
      final repo = _FakeAuthRepository();
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      final ok = await provider.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );

      expect(ok, isTrue);
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.isGuest, isFalse);
      expect(provider.user?.email, 'pemilik@example.com');
      expect(provider.errorMessage, isNull);
    });

    test('login dengan password salah mengisi errorMessage (US07-AC2)',
        () async {
      final repo = _FakeAuthRepository()
        ..onLogin = (_, _) async {
          throw const AuthApiException(
            'Invalid login credentials',
            code: 'invalid_credentials',
          );
        };
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      final ok = await provider.login(
        email: 'pemilik@example.com',
        password: 'salah',
      );

      expect(ok, isFalse);
      expect(provider.status, AuthStatus.guest);
      expect(provider.errorMessage, 'Email atau password salah');
    });

    test('register berhasil mengubah state menjadi authenticated (US06-AC1)',
        () async {
      final repo = _FakeAuthRepository();
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      final ok = await provider.register(
        email: 'baru@example.com',
        password: 'password123',
      );

      expect(ok, isTrue);
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.user?.email, 'baru@example.com');
    });

    test('register email duplikat mengisi pesan Email sudah terdaftar (US06-AC2)',
        () async {
      final repo = _FakeAuthRepository()
        ..onRegister = (_, _) async {
          throw const AuthApiException(
            'User already registered',
            code: 'user_already_exists',
          );
        };
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      final ok = await provider.register(
        email: 'lama@example.com',
        password: 'password123',
      );

      expect(ok, isFalse);
      expect(provider.status, AuthStatus.guest);
      expect(provider.errorMessage, 'Email sudah terdaftar');
    });

    test('logout mengakhiri session dan mengembalikan state ke guest (US07-AC3)',
        () async {
      final repo = _FakeAuthRepository();
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      await provider.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(provider.isAuthenticated, isTrue);

      await provider.logout();

      expect(provider.status, AuthStatus.guest);
      expect(provider.isGuest, isTrue);
      expect(provider.session, isNull);
    });
  });
}
