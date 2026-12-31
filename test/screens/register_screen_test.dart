// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/repositories/auth_repository.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/screens/register_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository extends AuthRepository {
  Future<AuthResponse> Function(String email, String password)? onRegister;
  Session? _session;

  @override
  Session? get currentSession => _session;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();

  @override
  Future<AuthResponse> register({
    required String email,
    required String password,
  }) async {
    if (onRegister != null) {
      final res = await onRegister!(email, password);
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

Widget _wrapRegisterScreen(AuthProvider provider) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: provider,
    child: MaterialApp(
      routes: {
        '/': (_) => const RegisterScreen(),
        '/my-kos': (_) => const Scaffold(body: Text('Halaman Kos Saya')),
      },
    ),
  );
}

void main() {
  group('RegisterScreen', () {
    testWidgets('validasi inline tampil saat field kosong atau password < 6',
        (tester) async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );

      await tester.pumpWidget(_wrapRegisterScreen(provider));

      await tester.tap(find.text('Daftar'));
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'pemilik@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '12345',
      );
      await tester.tap(find.text('Daftar'));
      await tester.pump();

      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
    });

    testWidgets('submit valid berhasil registrasi dan navigasi ke MyKosScreen (US06-AC1)',
        (tester) async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );

      await tester.pumpWidget(_wrapRegisterScreen(provider));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'baru@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(provider.isAuthenticated, isTrue);
      expect(find.text('Halaman Kos Saya'), findsOneWidget);
    });

    testWidgets('email duplikat menampilkan pesan Email sudah terdaftar (US06-AC2)',
        (tester) async {
      final repo = _FakeAuthRepository()
        ..onRegister = (_, _) async {
          throw const AuthApiException(
            'User already registered',
            code: 'user_already_exists',
          );
        };
      final provider = AuthProvider(repository: repo, listenAuthChanges: false);

      await tester.pumpWidget(_wrapRegisterScreen(provider));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'duplikat@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Email sudah terdaftar'), findsOneWidget);
      expect(find.text('Halaman Kos Saya'), findsNothing);
    });
  });
}
