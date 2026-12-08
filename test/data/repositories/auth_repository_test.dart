import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  // JWT dummy dengan payload {"sub":"user-1","exp":2000000000}.
  const dummyAccessToken =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJzdWIiOiJ1c2VyLTEiLCJleHAiOjIwMDAwMDAwMDB9.'
      'dummy-signature';

  Map<String, dynamic> sampleUserJson({
    List<Map<String, dynamic>>? identities,
  }) =>
      {
        'id': 'user-1',
        'aud': 'authenticated',
        'role': 'authenticated',
        'email': 'pemilik@example.com',
        'created_at': '2026-01-01T00:00:00.000Z',
        'app_metadata': {'provider': 'email', 'providers': ['email']},
        'user_metadata': <String, dynamic>{},
        'identities': identities ??
            [
              {
                'id': 'user-1',
                'user_id': 'user-1',
                'identity_data': {'email': 'pemilik@example.com'},
                'provider': 'email',
                'created_at': '2026-01-01T00:00:00.000Z',
                'updated_at': '2026-01-01T00:00:00.000Z',
              }
            ],
      };

  Map<String, dynamic> sampleSessionJson() => {
        'access_token': dummyAccessToken,
        'token_type': 'bearer',
        'expires_in': 3600,
        'expires_at': 2000000000,
        'refresh_token': 'refresh-token-123',
        'user': sampleUserJson(),
      };

  late HttpServer server;
  late SupabaseClient client;
  late AuthRepository repository;

  /// Handler HTTP yang bisa diganti per test case.
  late Future<void> Function(HttpRequest request) requestHandler;

  setUp(() async {
    requestHandler = (request) async {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write('{}');
      await request.response.close();
    };

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) => requestHandler(request));

    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'dummy-anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repository = AuthRepository(client: client);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  group('AuthRepository.register', () {
    test('register email baru sukses dan menghasilkan session (US06-AC1)',
        () async {
      String? capturedMethod;
      String? capturedPath;
      Map<String, dynamic>? capturedBody;

      requestHandler = (request) async {
        capturedMethod = request.method;
        capturedPath = request.uri.path;
        final bodyText = await utf8.decoder.bind(request).join();
        capturedBody = jsonDecode(bodyText) as Map<String, dynamic>;

        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(sampleSessionJson()));
        await request.response.close();
      };

      final response = await repository.register(
        email: 'pemilik@example.com',
        password: 'password123',
      );

      expect(capturedMethod, 'POST');
      expect(capturedPath, '/auth/v1/signup');
      expect(capturedBody?['email'], 'pemilik@example.com');
      expect(capturedBody?['password'], 'password123');
      expect(response.session, isNotNull);
      expect(response.user?.email, 'pemilik@example.com');
      expect(repository.currentSession, isNotNull);
      expect(repository.currentUser?.id, 'user-1');
    });

    test('email duplikat melempar AuthException dari server (US06-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.unprocessableEntity
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': 'user_already_exists',
            'message': 'User already registered',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.register(
          email: 'pemilik@example.com',
          password: 'password123',
        ),
        throwsA(isA<AuthException>()),
      );
      expect(repository.currentSession, isNull);
    });

    test(
        'email duplikat dengan identities kosong melempar AuthException (US06-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'user': sampleUserJson(identities: []),
            'session': null,
          }));
        await request.response.close();
      };

      await expectLater(
        repository.register(
          email: 'pemilik@example.com',
          password: 'password123',
        ),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('AuthRepository.login', () {
    test('login dengan kredensial benar menghasilkan session (US07-AC1)',
        () async {
      String? capturedMethod;
      String? capturedPath;
      String? capturedGrantType;
      Map<String, dynamic>? capturedBody;

      requestHandler = (request) async {
        capturedMethod = request.method;
        capturedPath = request.uri.path;
        capturedGrantType = request.uri.queryParameters['grant_type'];
        final bodyText = await utf8.decoder.bind(request).join();
        capturedBody = jsonDecode(bodyText) as Map<String, dynamic>;

        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(sampleSessionJson()));
        await request.response.close();
      };

      final response = await repository.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );

      expect(capturedMethod, 'POST');
      expect(capturedPath, '/auth/v1/token');
      expect(capturedGrantType, 'password');
      expect(capturedBody?['email'], 'pemilik@example.com');
      expect(capturedBody?['password'], 'password123');
      expect(response.session, isNotNull);
      expect(repository.currentSession?.accessToken, dummyAccessToken);
      expect(repository.currentUser?.email, 'pemilik@example.com');
    });

    test('login dengan password salah melempar AuthException (US07-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.badRequest
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': 'invalid_credentials',
            'message': 'Invalid login credentials',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.login(
          email: 'pemilik@example.com',
          password: 'salah',
        ),
        throwsA(isA<AuthException>()),
      );
      expect(repository.currentSession, isNull);
    });
  });

  group('AuthRepository.logout & session', () {
    test('cek session awal null dan logout mengembalikan session ke null (US07-AC3)',
        () async {
      expect(repository.currentSession, isNull);
      expect(repository.currentUser, isNull);

      requestHandler = (request) async {
        if (request.uri.path == '/auth/v1/token') {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(sampleSessionJson()));
        } else if (request.uri.path == '/auth/v1/logout') {
          request.response.statusCode = HttpStatus.noContent;
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
        await request.response.close();
      };

      await repository.login(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(repository.currentSession, isNotNull);

      await repository.logout();
      expect(repository.currentSession, isNull);
      expect(repository.currentUser, isNull);
    });
  });
}
