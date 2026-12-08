import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/data/repositories/kos_repository.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:provider/provider.dart';

class _FakeKosRepository extends KosRepository {
  Future<List<Kos>> Function() onFetchAll;
  Future<List<Kos>> Function(String ownerId)? onFetchByOwner;
  Future<Kos> Function(String id, int jumlahKamar)? onUpdateJumlahKamar;
  Future<void> Function(String id)? onDelete;

  _FakeKosRepository(
    this.onFetchAll, {
    this.onFetchByOwner,
    this.onUpdateJumlahKamar,
    this.onDelete,
  });

  @override
  Future<List<Kos>> fetchAll() => onFetchAll();

  @override
  Future<List<Kos>> fetchByOwner(String ownerId) =>
      onFetchByOwner != null ? onFetchByOwner!(ownerId) : Future.value([]);

  @override
  Future<Kos> updateJumlahKamar(String id, int jumlahKamar) =>
      onUpdateJumlahKamar != null
          ? onUpdateJumlahKamar!(id, jumlahKamar)
          : Future.value(_sampleKos(id: id, jumlahKamar: jumlahKamar));

  @override
  Future<void> delete(String id) =>
      onDelete != null ? onDelete!(id) : Future.value();
}

Kos _sampleKos({
  String id = 'uuid-1',
  String nama = 'Kos Melati',
  String area = 'Singaraja',
  int harga = 800000,
  int jumlahKamar = 3,
  List<String> fasilitas = const ['Wi-Fi', 'AC'],
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    nama: nama,
    area: area,
    harga: harga,
    jumlahKamar: jumlahKamar,
    fasilitas: fasilitas,
    deskripsi: 'Dekat kampus.',
    noWhatsapp: '081234567890',
  );
}

void main() {
  group('KosProvider unit tests', () {
    test('state awal tidak loading, items kosong, errorMessage null', () {
      final repo = _FakeKosRepository(() async => []);
      final provider = KosProvider(repository: repo);

      expect(provider.isLoading, isFalse);
      expect(provider.items, isEmpty);
      expect(provider.errorMessage, isNull);
    });

    test('loadKos meng-emit loading lalu data saat berhasil (US01-AC1)',
        () async {
      final completer = Completer<List<Kos>>();
      final repo = _FakeKosRepository(() => completer.future);
      final provider = KosProvider(repository: repo);

      final states = <({bool isLoading, int count, String? error})>[];
      provider.addListener(() {
        states.add((
          isLoading: provider.isLoading,
          count: provider.items.length,
          error: provider.errorMessage,
        ));
      });

      final future = provider.loadKos();

      // Saat menunggu repository, state harus loading tanpa error.
      expect(provider.isLoading, isTrue);
      expect(provider.errorMessage, isNull);

      completer.complete([
        _sampleKos(id: 'uuid-1', nama: 'Kos Melati'),
        _sampleKos(id: 'uuid-2', nama: 'Kos Mawar'),
      ]);
      await future;

      expect(states, [
        (isLoading: true, count: 0, error: null),
        (isLoading: false, count: 2, error: null),
      ]);
      expect(provider.items.map((k) => k.nama), ['Kos Melati', 'Kos Mawar']);
    });

    test('loadKos meng-emit loading lalu list kosong saat DB kosong (US01-AC2)',
        () async {
      final repo = _FakeKosRepository(() async => []);
      final provider = KosProvider(repository: repo);

      await provider.loadKos();

      expect(provider.isLoading, isFalse);
      expect(provider.items, isEmpty);
      expect(provider.errorMessage, isNull);
    });

    test('loadKos meng-emit loading lalu error saat repository melempar error (US01-AC3)',
        () async {
      final completer = Completer<List<Kos>>();
      final repo = _FakeKosRepository(() => completer.future);
      final provider = KosProvider(repository: repo);

      final loadingHistory = <bool>[];
      provider.addListener(() {
        loadingHistory.add(provider.isLoading);
      });

      final future = provider.loadKos();
      completer.completeError(Exception('Network unreachable'));
      await future;

      expect(loadingHistory, [true, false]);
      expect(provider.isLoading, isFalse);
      expect(provider.items, isEmpty);
      expect(provider.errorMessage, isNotNull);
    });

    test('loadKos dapat dicoba ulang setelah error dan mereset errorMessage',
        () async {
      var shouldFail = true;
      final repo = _FakeKosRepository(() async {
        if (shouldFail) {
          throw Exception('Offline');
        }
        return [_sampleKos()];
      });
      final provider = KosProvider(repository: repo);

      await provider.loadKos();
      expect(provider.errorMessage, isNotNull);
      expect(provider.items, isEmpty);

      shouldFail = false;
      await provider.loadKos();
      expect(provider.errorMessage, isNull);
      expect(provider.items, hasLength(1));
    });

    test('loadKos mengabaikan pemanggilan ganda saat masih loading', () async {
      var callCount = 0;
      final completer = Completer<List<Kos>>();
      final repo = _FakeKosRepository(() {
        callCount++;
        return completer.future;
      });
      final provider = KosProvider(repository: repo);

      final first = provider.loadKos();
      final second = provider.loadKos();

      completer.complete([_sampleKos()]);
      await Future.wait([first, second]);

      expect(callCount, 1);
    });

    test('setAreaQuery menyaring kos berdasarkan area secara case-insensitive (US02-AC1)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', area: 'Singaraja'),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', area: 'Denpasar'),
            _sampleKos(
              id: 'uuid-3',
              nama: 'Kos Kenanga',
              area: 'Jl. Udayana, SINGARAJA',
            ),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      expect(provider.areaQuery, '');
      expect(provider.isFiltered, isFalse);
      expect(provider.items, hasLength(3));

      provider.setAreaQuery('singaraja');

      expect(provider.areaQuery, 'singaraja');
      expect(provider.isFiltered, isTrue);
      expect(provider.items.map((k) => k.id), ['uuid-1', 'uuid-3']);
    });

    test('setAreaQuery mengembalikan list kosong jika tidak ada area yang cocok (US02-AC2)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', area: 'Singaraja'),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setAreaQuery('ubud');

      expect(provider.isFiltered, isTrue);
      expect(provider.hasData, isTrue);
      expect(provider.items, isEmpty);
    });

    test('setAreaQuery memangkas spasi dan memulihkan semua kos saat dikosongkan',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', area: 'Singaraja'),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', area: 'Denpasar'),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setAreaQuery('  denpasar  ');
      expect(provider.isFiltered, isTrue);
      expect(provider.items.map((k) => k.id), ['uuid-2']);

      provider.setAreaQuery('   ');
      expect(provider.isFiltered, isFalse);
      expect(provider.items, hasLength(2));
    });

    test('setAreaQuery dengan nilai sama tidak memicu notifyListeners ulang',
        () async {
      final provider = KosProvider(repository: _FakeKosRepository(() async => []));
      var notifyCount = 0;
      provider.addListener(() => notifyCount++);

      provider.setAreaQuery('singaraja');
      provider.setAreaQuery('singaraja');

      expect(notifyCount, 1);
    });

    test('loadKos mempertahankan filter areaQuery yang aktif', () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', area: 'Singaraja'),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', area: 'Denpasar'),
          ]);
      final provider = KosProvider(repository: repo);
      provider.setAreaQuery('singaraja');

      await provider.loadKos();

      expect(provider.items.map((k) => k.id), ['uuid-1']);
    });

    test('setMaxHarga menyaring kos dengan harga <= batas maksimal (US03-AC1)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
            _sampleKos(id: 'uuid-2', nama: 'Kos Kenanga', harga: 1000000),
            _sampleKos(id: 'uuid-3', nama: 'Kos Mawar', harga: 1500000),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      expect(provider.maxHarga, isNull);
      expect(provider.isFiltered, isFalse);

      provider.setMaxHarga(1000000);

      expect(provider.maxHarga, 1000000);
      expect(provider.isFiltered, isTrue);
      expect(provider.items.map((k) => k.id), ['uuid-1', 'uuid-2']);
    });

    test('setMaxHarga mengembalikan list kosong jika tidak ada kos memenuhi batas (US03-AC2)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', harga: 1500000),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setMaxHarga(500000);

      expect(provider.isFiltered, isTrue);
      expect(provider.hasData, isTrue);
      expect(provider.items, isEmpty);
    });

    test('setMaxHarga(null) menghapus filter harga dan nilai negatif diabaikan menjadi null',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', harga: 1500000),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setMaxHarga(1000000);
      expect(provider.items, hasLength(1));

      provider.setMaxHarga(null);
      expect(provider.maxHarga, isNull);
      expect(provider.isFiltered, isFalse);
      expect(provider.items, hasLength(2));

      provider.setMaxHarga(-100);
      expect(provider.maxHarga, isNull);
      expect(provider.isFiltered, isFalse);
    });

    test('setMaxHarga dan setAreaQuery bekerja bersamaan (logika AND)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(
              id: 'uuid-1',
              nama: 'Kos Melati',
              area: 'Singaraja',
              harga: 800000,
            ),
            _sampleKos(
              id: 'uuid-2',
              nama: 'Kos Kenanga',
              area: 'Singaraja',
              harga: 1500000,
            ),
            _sampleKos(
              id: 'uuid-3',
              nama: 'Kos Mawar',
              area: 'Denpasar',
              harga: 700000,
            ),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setAreaQuery('singaraja');
      provider.setMaxHarga(1000000);

      expect(provider.items.map((k) => k.id), ['uuid-1']);
    });

    test('setMaxHarga dengan nilai sama tidak memicu notifyListeners ulang dan loadKos mempertahankan filter',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', harga: 1500000),
          ]);
      final provider = KosProvider(repository: repo);
      var notifyCount = 0;
      provider.addListener(() => notifyCount++);

      provider.setMaxHarga(1000000);
      provider.setMaxHarga(1000000);
      expect(notifyCount, 1);

      await provider.loadKos();
      expect(provider.items.map((k) => k.id), ['uuid-1']);
    });

    test('setSelectedFasilitas menyaring kos dengan logika AND (US04-AC1)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(
              id: 'uuid-1',
              nama: 'Kos A',
              fasilitas: const ['Wi-Fi', 'AC'],
            ),
            _sampleKos(
              id: 'uuid-2',
              nama: 'Kos B',
              fasilitas: const ['Wi-Fi'],
            ),
            _sampleKos(
              id: 'uuid-3',
              nama: 'Kos C',
              fasilitas: const ['AC', 'Wi-Fi', 'Kasur'],
            ),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      expect(provider.selectedFasilitas, isEmpty);
      expect(provider.isFiltered, isFalse);

      provider.setSelectedFasilitas(['Wi-Fi', 'AC']);

      expect(provider.selectedFasilitas, {'Wi-Fi', 'AC'});
      expect(provider.isFiltered, isTrue);
      expect(provider.items.map((k) => k.id), ['uuid-1', 'uuid-3']);
    });

    test('setSelectedFasilitas mengembalikan list kosong jika tidak ada kombinasi yang cocok (US04-AC2)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(
              id: 'uuid-1',
              nama: 'Kos A',
              fasilitas: const ['Wi-Fi', 'AC'],
            ),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setSelectedFasilitas(['Wi-Fi', 'Parkir Motor']);

      expect(provider.isFiltered, isTrue);
      expect(provider.hasData, isTrue);
      expect(provider.items, isEmpty);
    });

    test('setSelectedFasilitas bekerja bersamaan dengan areaQuery dan maxHarga (logika AND)',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(
              id: 'uuid-1',
              nama: 'Kos Cocok',
              area: 'Singaraja',
              harga: 900000,
              fasilitas: const ['Wi-Fi', 'AC'],
            ),
            _sampleKos(
              id: 'uuid-2',
              nama: 'Kos Mahal',
              area: 'Singaraja',
              harga: 1500000,
              fasilitas: const ['Wi-Fi', 'AC'],
            ),
            _sampleKos(
              id: 'uuid-3',
              nama: 'Kos Beda Area',
              area: 'Denpasar',
              harga: 800000,
              fasilitas: const ['Wi-Fi', 'AC'],
            ),
            _sampleKos(
              id: 'uuid-4',
              nama: 'Kos Kurang Fasilitas',
              area: 'Singaraja',
              harga: 800000,
              fasilitas: const ['Wi-Fi'],
            ),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      provider.setAreaQuery('singaraja');
      provider.setMaxHarga(1000000);
      provider.setSelectedFasilitas(['Wi-Fi', 'AC']);

      expect(provider.items.map((k) => k.id), ['uuid-1']);
    });

    test('setSelectedFasilitas dengan set sama tidak memicu notifyListeners ulang dan kosong memulihkan data',
        () async {
      final repo = _FakeKosRepository(() async => [
            _sampleKos(id: 'uuid-1', fasilitas: const ['Wi-Fi']),
            _sampleKos(id: 'uuid-2', fasilitas: const ['AC']),
          ]);
      final provider = KosProvider(repository: repo);
      await provider.loadKos();

      var notifyCount = 0;
      provider.addListener(() => notifyCount++);

      provider.setSelectedFasilitas(['Wi-Fi']);
      provider.setSelectedFasilitas(['Wi-Fi']);
      expect(notifyCount, 1);
      expect(provider.items.map((k) => k.id), ['uuid-1']);

      provider.setSelectedFasilitas(const []);
      expect(notifyCount, 2);
      expect(provider.isFiltered, isFalse);
      expect(provider.items, hasLength(2));
    });
  });

  group('KosProvider widget tests', () {
    Widget buildTestWidget(KosProvider provider) {
      return ChangeNotifierProvider<KosProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Consumer<KosProvider>(
              builder: (context, kos, _) {
                if (kos.isLoading) {
                  return const CircularProgressIndicator();
                }
                if (kos.errorMessage != null) {
                  return Column(
                    children: [
                      Text(kos.errorMessage!),
                      ElevatedButton(
                        onPressed: kos.loadKos,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  );
                }
                if (kos.items.isEmpty) {
                  return const Text('Belum ada kos tersedia');
                }
                return ListView(
                  children: kos.items.map((e) => Text(e.nama)).toList(),
                );
              },
            ),
          ),
        ),
      );
    }

    testWidgets('widget bereaksi dari loading ke daftar data (US01-AC1)',
        (WidgetTester tester) async {
      final completer = Completer<List<Kos>>();
      final provider = KosProvider(
        repository: _FakeKosRepository(() => completer.future),
      );

      await tester.pumpWidget(buildTestWidget(provider));

      unawaited(provider.loadKos());
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([_sampleKos(nama: 'Kos Melati')]);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Kos Melati'), findsOneWidget);
    });

    testWidgets('widget bereaksi dari loading ke pesan error & coba lagi (US01-AC3)',
        (WidgetTester tester) async {
      var shouldFail = true;
      final provider = KosProvider(
        repository: _FakeKosRepository(() async {
          if (shouldFail) throw Exception('Offline');
          return [_sampleKos(nama: 'Kos Berhasil')];
        }),
      );

      await tester.pumpWidget(buildTestWidget(provider));
      await provider.loadKos();
      await tester.pump();

      expect(find.textContaining('Gagal memuat daftar kos'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Berhasil'), findsOneWidget);
    });
  });

  group('KosProvider Slice 4 (loadMyKos & deleteKos)', () {
    test('loadMyKos memuat daftar kos milik owner (T17)', () async {
      final repo = _FakeKosRepository(
        () async => const [],
        onFetchByOwner: (ownerId) async => [
          _sampleKos(id: 'uuid-1', nama: 'Kos Owner'),
        ],
      );
      final provider = KosProvider(repository: repo);

      await provider.loadMyKos('owner-1');

      expect(provider.isMyKosLoading, isFalse);
      expect(provider.myKosErrorMessage, isNull);
      expect(provider.myItems, hasLength(1));
      expect(provider.myItems.first.nama, 'Kos Owner');
    });

    test('loadMyKos mengisi myKosErrorMessage saat gagal', () async {
      final repo = _FakeKosRepository(
        () async => const [],
        onFetchByOwner: (_) async => throw Exception('Offline'),
      );
      final provider = KosProvider(repository: repo);

      await provider.loadMyKos('owner-1');

      expect(provider.isMyKosLoading, isFalse);
      expect(provider.myKosErrorMessage, isNotNull);
    });

    test('deleteKos menghapus item dari myItems dan items saat sukses (US10-AC1)',
        () async {
      String? deletedId;
      final repo = _FakeKosRepository(
        () async => [_sampleKos(id: 'uuid-1'), _sampleKos(id: 'uuid-2')],
        onFetchByOwner: (_) async =>
            [_sampleKos(id: 'uuid-1'), _sampleKos(id: 'uuid-2')],
        onDelete: (id) async {
          deletedId = id;
        },
      );
      final provider = KosProvider(repository: repo);
      await provider.loadKos();
      await provider.loadMyKos('owner-1');

      final success = await provider.deleteKos('uuid-1');

      expect(success, isTrue);
      expect(deletedId, 'uuid-1');
      expect(provider.myItems.map((k) => k.id), ['uuid-2']);
      expect(provider.items.map((k) => k.id), ['uuid-2']);
    });

    test('deleteKos mengembalikan false dan tidak mengubah list saat ditolak (US10-AC2)',
        () async {
      final repo = _FakeKosRepository(
        () async => [_sampleKos(id: 'uuid-1')],
        onFetchByOwner: (_) async => [_sampleKos(id: 'uuid-1')],
        onDelete: (_) async => throw Exception('RLS denied'),
      );
      final provider = KosProvider(repository: repo);
      await provider.loadKos();
      await provider.loadMyKos('owner-1');

      final success = await provider.deleteKos('uuid-1');

      expect(success, isFalse);
      expect(provider.myItems, hasLength(1));
      expect(provider.items, hasLength(1));
    });

    test(
        'updateJumlahKamar memperbarui myItems dan items serta mengembalikan true (T21)',
        () async {
      final repo = _FakeKosRepository(
        () async => [_sampleKos(id: 'uuid-1', jumlahKamar: 3)],
        onFetchByOwner: (_) async => [_sampleKos(id: 'uuid-1', jumlahKamar: 3)],
        onUpdateJumlahKamar: (id, jumlahKamar) async =>
            _sampleKos(id: id, jumlahKamar: jumlahKamar),
      );
      final provider = KosProvider(repository: repo);
      await provider.loadKos();
      await provider.loadMyKos('owner-1');

      final success = await provider.updateJumlahKamar('uuid-1', 0);

      expect(success, isTrue);
      expect(provider.isUpdatingKamar('uuid-1'), isFalse);
      expect(provider.myItems.first.jumlahKamar, 0);
      expect(provider.myItems.first.isPenuh, isTrue);
      expect(provider.items.first.jumlahKamar, 0);
      expect(provider.items.first.isPenuh, isTrue);
    });

    test('updateJumlahKamar menolak angka negatif tanpa memanggil repository',
        () async {
      var called = false;
      final repo = _FakeKosRepository(
        () async => [_sampleKos(id: 'uuid-1', jumlahKamar: 1)],
        onUpdateJumlahKamar: (id, jumlahKamar) async {
          called = true;
          return _sampleKos(id: id, jumlahKamar: jumlahKamar);
        },
      );
      final provider = KosProvider(repository: repo);

      final success = await provider.updateJumlahKamar('uuid-1', -1);

      expect(success, isFalse);
      expect(called, isFalse);
    });

    test(
        'updateJumlahKamar mengembalikan false dan mereset isUpdatingKamar saat gagal',
        () async {
      final repo = _FakeKosRepository(
        () async => [_sampleKos(id: 'uuid-1', jumlahKamar: 2)],
        onFetchByOwner: (_) async => [_sampleKos(id: 'uuid-1', jumlahKamar: 2)],
        onUpdateJumlahKamar: (_, _) async => throw Exception('Offline'),
      );
      final provider = KosProvider(repository: repo);
      await provider.loadKos();
      await provider.loadMyKos('owner-1');

      final success = await provider.updateJumlahKamar('uuid-1', 5);

      expect(success, isFalse);
      expect(provider.isUpdatingKamar('uuid-1'), isFalse);
      expect(provider.myItems.first.jumlahKamar, 2);
      expect(provider.items.first.jumlahKamar, 2);
    });
  });
}
