import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/data/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const sampleRow1 = {
    'id': 'uuid-1',
    'owner_id': 'owner-1',
    'nama': 'Kos Melati',
    'area': 'Singaraja',
    'harga': 800000,
    'jumlah_kamar': 3,
    'fasilitas': ['Wi-Fi', 'AC'],
    'deskripsi': 'Dekat kampus.',
    'no_whatsapp': '081234567890',
    'created_at': '2026-01-02T00:00:00.000Z',
    'updated_at': '2026-01-02T00:00:00.000Z',
  };

  const sampleRow2 = {
    'id': 'uuid-2',
    'owner_id': 'owner-2',
    'nama': 'Kos Mawar',
    'area': 'Buleleng',
    'harga': 650000,
    'jumlah_kamar': 0,
    'fasilitas': ['Wi-Fi'],
    'deskripsi': '',
    'no_whatsapp': '089876543210',
    'created_at': '2026-01-01T00:00:00.000Z',
    'updated_at': '2026-01-01T00:00:00.000Z',
  };

  late HttpServer server;
  late SupabaseClient client;
  late KosRepository repository;

  /// Handler HTTP yang bisa diganti per test case.
  late Future<void> Function(HttpRequest request) requestHandler;

  setUp(() async {
    requestHandler = (request) async {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write('[]');
      await request.response.close();
    };

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) => requestHandler(request));

    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'dummy-anon-key',
      accessToken: () async => null,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      postgrestOptions: const PostgrestClientOptions(retryEnabled: false),
    );
    repository = KosRepository(client: client);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  group('KosRepository.fetchAll', () {
    test('mengembalikan daftar Kos dari Supabase (US01-AC1)', () async {
      Uri? capturedUri;
      String? capturedMethod;

      requestHandler = (request) async {
        capturedUri = request.uri;
        capturedMethod = request.method;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode([sampleRow1, sampleRow2]));
        await request.response.close();
      };

      final result = await repository.fetchAll();

      expect(capturedMethod, 'GET');
      expect(capturedUri?.path, '/rest/v1/kos');
      expect(capturedUri?.queryParameters['select'], '*');
      expect(capturedUri?.queryParameters['order'], 'created_at.desc.nullslast');

      expect(result, hasLength(2));
      expect(result[0], isA<Kos>());
      expect(result[0].id, 'uuid-1');
      expect(result[0].nama, 'Kos Melati');
      expect(result[1].id, 'uuid-2');
      expect(result[1].isPenuh, isTrue);
    });

    test('mengembalikan list kosong jika tidak ada kos di database (US01-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write('[]');
        await request.response.close();
      };

      final result = await repository.fetchAll();

      expect(result, isEmpty);
    });

    test('melempar exception saat koneksi gagal / offline (US01-AC3)',
        () async {
      // Tutup server agar koneksi ditolak (mensimulasikan offline/unreachable).
      await server.close(force: true);

      await expectLater(
        repository.fetchAll(),
        throwsA(isA<Exception>()),
      );
    });

    test('melempar PostgrestException saat server mengembalikan error',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.internalServerError
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': '500',
            'message': 'Internal Server Error',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.fetchAll(),
        throwsA(isA<PostgrestException>()),
      );
    });
  });

  group('KosRepository Slice 4 (fetchByOwner, insert, update, delete)', () {
    const inputKos = Kos(
      id: 'uuid-1',
      ownerId: 'owner-1',
      nama: 'Kos Melati',
      area: 'Singaraja',
      harga: 800000,
      jumlahKamar: 3,
      fasilitas: ['Wi-Fi', 'AC'],
      deskripsi: 'Dekat kampus.',
      noWhatsapp: '081234567890',
    );

    test('fetchByOwner mengambil kos milik owner tertentu', () async {
      Uri? capturedUri;
      String? capturedMethod;

      requestHandler = (request) async {
        capturedUri = request.uri;
        capturedMethod = request.method;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode([sampleRow1]));
        await request.response.close();
      };

      final result = await repository.fetchByOwner('owner-1');

      expect(capturedMethod, 'GET');
      expect(capturedUri?.path, '/rest/v1/kos');
      expect(capturedUri?.queryParameters['owner_id'], 'eq.owner-1');
      expect(result, hasLength(1));
      expect(result.first.ownerId, 'owner-1');
    });

    test('insert menyimpan listing baru dan mengembalikan Kos (US08-AC1)',
        () async {
      String? capturedMethod;
      String? capturedBody;

      requestHandler = (request) async {
        capturedMethod = request.method;
        capturedBody = await utf8.decoder.bind(request).join();
        request.response
          ..statusCode = HttpStatus.created
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(sampleRow1));
        await request.response.close();
      };

      final result = await repository.insert(inputKos);

      expect(capturedMethod, 'POST');
      final decoded = jsonDecode(capturedBody!) as Map<String, dynamic>;
      expect(decoded['owner_id'], 'owner-1');
      expect(decoded['nama'], 'Kos Melati');
      expect(result.id, 'uuid-1');
    });

    test('update memperbarui listing dan mengembalikan Kos terbaru (US09-AC1)',
        () async {
      Uri? capturedUri;
      String? capturedMethod;
      String? capturedBody;

      requestHandler = (request) async {
        capturedUri = request.uri;
        capturedMethod = request.method;
        capturedBody = await utf8.decoder.bind(request).join();
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            ...sampleRow1,
            'nama': 'Kos Melati Baru',
          }));
        await request.response.close();
      };

      final result = await repository.update(
        const Kos(
          id: 'uuid-1',
          ownerId: 'owner-1',
          nama: 'Kos Melati Baru',
          area: 'Singaraja',
          harga: 800000,
          jumlahKamar: 3,
          fasilitas: ['Wi-Fi', 'AC'],
          deskripsi: 'Dekat kampus.',
          noWhatsapp: '081234567890',
        ),
      );

      expect(capturedMethod, 'PATCH');
      expect(capturedUri?.queryParameters['id'], 'eq.uuid-1');
      final decoded = jsonDecode(capturedBody!) as Map<String, dynamic>;
      expect(decoded['nama'], 'Kos Melati Baru');
      expect(decoded['updated_at'], isNotNull);
      expect(result.nama, 'Kos Melati Baru');
    });

    test('update ditolak RLS (403) melempar PostgrestException (US09-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.forbidden
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': '42501',
            'message': 'new row violates row-level security policy',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.update(inputKos),
        throwsA(isA<PostgrestException>()),
      );
    });

    test('delete menghapus listing berdasarkan id (US10-AC1)', () async {
      Uri? capturedUri;
      String? capturedMethod;

      requestHandler = (request) async {
        capturedUri = request.uri;
        capturedMethod = request.method;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(sampleRow1));
        await request.response.close();
      };

      await repository.delete('uuid-1');

      expect(capturedMethod, 'DELETE');
      expect(capturedUri?.queryParameters['id'], 'eq.uuid-1');
    });

    test('delete ditolak RLS (403) melempar PostgrestException (US10-AC2)',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.forbidden
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': '42501',
            'message': 'new row violates row-level security policy',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.delete('uuid-2'),
        throwsA(isA<PostgrestException>()),
      );
    });
  });

  group('KosRepository Slice 5 (updateJumlahKamar)', () {
    test('updateJumlahKamar mengirim PATCH jumlah_kamar dan mengembalikan Kos (T21)',
        () async {
      Uri? capturedUri;
      String? capturedMethod;
      Map<String, dynamic>? capturedBody;

      requestHandler = (request) async {
        capturedUri = request.uri;
        capturedMethod = request.method;
        capturedBody =
            jsonDecode(await utf8.decodeStream(request)) as Map<String, dynamic>;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            ...sampleRow1,
            'jumlah_kamar': 0,
          }));
        await request.response.close();
      };

      final updated = await repository.updateJumlahKamar('uuid-1', 0);

      expect(capturedMethod, 'PATCH');
      expect(capturedUri?.path, '/rest/v1/kos');
      expect(capturedUri?.queryParameters['id'], 'eq.uuid-1');
      expect(capturedBody?['jumlah_kamar'], 0);
      expect(capturedBody?['updated_at'], isA<String>());
      expect(updated.jumlahKamar, 0);
      expect(updated.isPenuh, isTrue);
    });

    test('updateJumlahKamar melempar ArgumentError jika jumlahKamar negatif',
        () async {
      await expectLater(
        repository.updateJumlahKamar('uuid-1', -1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updateJumlahKamar ditolak RLS (403) melempar PostgrestException',
        () async {
      requestHandler = (request) async {
        request.response
          ..statusCode = HttpStatus.forbidden
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'code': '42501',
            'message': 'new row violates row-level security policy',
          }));
        await request.response.close();
      };

      await expectLater(
        repository.updateJumlahKamar('uuid-2', 5),
        throwsA(isA<PostgrestException>()),
      );
    });
  });
}
