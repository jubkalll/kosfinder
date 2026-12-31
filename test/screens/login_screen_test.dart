// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/repositories/auth_repository.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository extends AuthRepository {
  Future<AuthResponse> Function(String email, String password)? onLogin;
  Session? _session;

  @override
  Session? get currentSession => _session;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    if (onLogin != null) {
      final res = await onLogin!(email, password);
      _session = res.session;
      return res;
    }
    _session = Session(
      accessToken: 'token',
      tokenType: 'bearer',
      user: User(
        id: 'user-1',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        email: email,
        createdAt: '2026-01-01T00:00:00.000Z',
      ),
    );
    return AuthResponse(session: _session, user: _session!.user);
  }
}

Widget _wrapLoginScreen(AuthProvider provider) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: provider,
    child: MaterialApp(
      routes: {
        '/': (_) => const LoginScreen(),
        '/my-kos': (_) => const Scaffold(body: Text('Halaman Kos Saya')),
      },
    ),
  );
}

void main() {
  group('LoginScreen', () {
    testWidgets('login valid menavigasi ke MyKosScreen (US07-AC1)',
        (tester) async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );

      await tester.pumpWidget(_wrapLoginScreen(provider));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'pemilik@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(provider.isAuthenticated, isTrue);
      expect(find.text('Halaman Kos Saya'), findsOneWidget);
    });

    testWidgets('password salah menampilkan pesan Email atau password salah (US07-AC2)',
        (tester) async {
      final repo = _FakeAuthRepository()
        ..onLogin = (_, _) async {
          throw const AuthApiException(
            'Invalid login credentials',
            code: 'invalid_credentials',
          );
        };
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      await tester.pumpWidget(_wrapLoginScreen(provider));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'pemilik@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'salah',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Email atau password salah'), findsOneWidget);
      expect(find.text('Halaman Kos Saya'), findsNothing);
    });
  });
}
