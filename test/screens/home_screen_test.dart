import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/data/repositories/kos_repository.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosRepository extends KosRepository {
  Future<List<Kos>> Function() onFetchAll;

  _FakeKosRepository(this.onFetchAll);

  @override
  Future<List<Kos>> fetchAll() => onFetchAll();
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

Widget _wrapWithProvider(
  KosProvider provider, {
  ValueChanged<Kos>? onTapKos,
}) {
  return ChangeNotifierProvider<KosProvider>.value(
    value: provider,
    child: MaterialApp(
      home: HomeScreen(onTapKos: onTapKos),
    ),
  );
}

void main() {
  group('formatRupiah', () {
    test('memformat nominal dengan pemisah ribuan titik', () {
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(500), 'Rp500');
      expect(formatRupiah(800000), 'Rp800.000');
      expect(formatRupiah(1500000), 'Rp1.500.000');
    });
  });

  group('HomeScreen', () {
    testWidgets('menampilkan loading indicator saat memuat data',
        (WidgetTester tester) async {
      final completer = Completer<List<Kos>>();
      final provider = KosProvider(
        repository: _FakeKosRepository(() => completer.future),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      // Post-frame callback memanggil loadKos() -> memicu state loading.
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets(
        'menampilkan kartu kos dengan nama, area, harga, kamar/Penuh, dan ikon placeholder (US01-AC1)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos Melati',
                area: 'Singaraja',
                harga: 800000,
                jumlahKamar: 3,
              ),
              _sampleKos(
                id: 'uuid-2',
                nama: 'Kos Mawar',
                area: 'Buleleng',
                harga: 1200000,
                jumlahKamar: 0,
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      // Kartu pertama: tersedia
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Singaraja'), findsOneWidget);
      expect(find.text('Rp800.000/bulan'), findsOneWidget);
      expect(find.text('3 kamar tersedia'), findsOneWidget);

      // Kartu kedua: penuh (jumlah_kamar == 0)
      expect(find.text('Kos Mawar'), findsOneWidget);
      expect(find.text('Buleleng'), findsOneWidget);
      expect(find.text('Rp1.200.000/bulan'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsNothing);

      // Ikon placeholder tampil di setiap kartu
      expect(find.byIcon(Icons.home_work_outlined), findsNWidgets(2));
    });

    testWidgets('menampilkan "Belum ada kos tersedia" saat daftar kosong (US01-AC2)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => []),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada kos tersedia'), findsOneWidget);
    });

    testWidgets(
        'menampilkan pesan error dan tombol Coba Lagi saat gagal, lalu memuat ulang saat ditekan (US01-AC3)',
        (WidgetTester tester) async {
      var shouldFail = true;
      final provider = KosProvider(
        repository: _FakeKosRepository(() async {
          if (shouldFail) throw Exception('Offline');
          return [_sampleKos(nama: 'Kos Pemulihan')];
        }),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal memuat daftar kos'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Pemulihan'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });

    testWidgets('memanggil onTapKos saat kartu kos ditekan',
        (WidgetTester tester) async {
      Kos? tappedKos;
      final sample = _sampleKos(id: 'uuid-99', nama: 'Kos Anggrek');
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [sample]),
      );

      await tester.pumpWidget(
        _wrapWithProvider(provider, onTapKos: (kos) => tappedKos = kos),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kos Anggrek'));
      await tester.pump();

      expect(tappedKos, equals(sample));
    });

    testWidgets(
        'ketik "singaraja" menampilkan kos area Singaraja secara case-insensitive (US02-AC1)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos Melati',
                area: 'Singaraja',
              ),
              _sampleKos(
                id: 'uuid-2',
                nama: 'Kos Mawar',
                area: 'Buleleng',
              ),
              _sampleKos(
                id: 'uuid-3',
                nama: 'Kos Kenanga',
                area: 'Jl. Ahmad Yani, Singaraja',
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'singaraja');
      await tester.pump();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Kenanga'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsNothing);
    });

    testWidgets(
        'ketik kata kunci tidak cocok menampilkan "Tidak ada kos ditemukan" (US02-AC2)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos Melati',
                area: 'Singaraja',
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'denpasar');
      await tester.pump();

      expect(find.text('Tidak ada kos ditemukan'), findsOneWidget);
      expect(find.text('Belum ada kos tersedia'), findsNothing);
      expect(find.text('Kos Melati'), findsNothing);
    });

    testWidgets('tombol clear menghapus pencarian dan menampilkan semua kos kembali',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(id: 'uuid-1', nama: 'Kos Melati', area: 'Singaraja'),
              _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', area: 'Denpasar'),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'singaraja');
      await tester.pump();
      expect(find.text('Kos Mawar'), findsNothing);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();

      expect(provider.areaQuery, isEmpty);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsOneWidget);
    });

    testWidgets(
        'set maks harga Rp1.000.000 hanya menampilkan kos <= harga itu (US03-AC1)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos Melati',
                harga: 800000,
              ),
              _sampleKos(
                id: 'uuid-2',
                nama: 'Kos Mawar',
                harga: 1500000,
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Harga maks'));
      await tester.pumpAndSettle();

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogField, '1000000');
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Maks Rp1.000.000'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsNothing);
    });

    testWidgets(
        'filter harga maksimal tanpa hasil menampilkan "Tidak ada kos ditemukan" (US03-AC2)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos Melati',
                harga: 800000,
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Harga maks'));
      await tester.pumpAndSettle();

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogField, '500000');
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada kos ditemukan'), findsOneWidget);
      expect(find.text('Belum ada kos tersedia'), findsNothing);
      expect(find.text('Kos Melati'), findsNothing);
    });

    testWidgets(
        'preset chip dan reset/hapus filter harga mengembalikan daftar semua kos',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
              _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', harga: 1500000),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Harga maks'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rp1.000.000'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsNothing);

      // Buka dialog lagi dan tekan Reset untuk membersihkan filter harga.
      await tester.tap(find.text('Maks Rp1.000.000'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(provider.maxHarga, isNull);
      expect(find.text('Harga maks'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsOneWidget);
    });

    testWidgets('ikon hapus pada chip filter harga membersihkan filter langsung',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
              _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', harga: 1500000),
            ]),
      );
      provider.setMaxHarga(1000000);

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.text('Maks Rp1.000.000'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsNothing);

      await tester.tap(find.byTooltip('Hapus filter harga'));
      await tester.pump();

      expect(provider.maxHarga, isNull);
      expect(find.text('Harga maks'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsOneWidget);
    });

    testWidgets('input harga non-angka menampilkan pesan validasi inline',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(id: 'uuid-1', nama: 'Kos Melati', harga: 800000),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Harga maks'));
      await tester.pumpAndSettle();

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogField, 'abc');
      await tester.tap(find.text('Terapkan'));
      await tester.pump();

      expect(find.text('Masukkan angka harga yang valid'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(provider.maxHarga, isNull);
    });

    testWidgets(
        'pilih fasilitas Wi-Fi + AC hanya menampilkan kos dengan keduanya (US04-AC1)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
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
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fasilitas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wi-Fi'));
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Fasilitas (2)'), findsOneWidget);
      expect(find.text('Kos A'), findsOneWidget);
      expect(find.text('Kos B'), findsNothing);
    });

    testWidgets(
        'filter fasilitas tanpa hasil menampilkan "Tidak ada kos ditemukan" (US04-AC2)',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(
                id: 'uuid-1',
                nama: 'Kos A',
                fasilitas: const ['Wi-Fi'],
              ),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fasilitas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wi-Fi'));
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada kos ditemukan'), findsOneWidget);
      expect(find.text('Belum ada kos tersedia'), findsNothing);
      expect(find.text('Kos A'), findsNothing);
    });

    testWidgets(
        'reset dan ikon hapus pada chip filter fasilitas mengembalikan semua kos',
        (WidgetTester tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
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
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      // Pilih Wi-Fi + AC via dialog lalu terapkan.
      await tester.tap(find.text('Fasilitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wi-Fi'));
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Kos B'), findsNothing);

      // Hapus langsung dari ikon hapus chip.
      await tester.tap(find.byTooltip('Hapus filter fasilitas'));
      await tester.pump();

      expect(provider.selectedFasilitas, isEmpty);
      expect(find.text('Fasilitas'), findsOneWidget);
      expect(find.text('Kos A'), findsOneWidget);
      expect(find.text('Kos B'), findsOneWidget);

      // Pilih lagi lalu reset dari dalam dialog.
      await tester.tap(find.text('Fasilitas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.text('Kos B'), findsNothing);

      await tester.tap(find.text('Fasilitas (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(provider.selectedFasilitas, isEmpty);
      expect(find.text('Kos A'), findsOneWidget);
      expect(find.text('Kos B'), findsOneWidget);
    });

    testWidgets(
        'menampilkan badge Tersedia hijau saat kamar > 0 dan badge Penuh merah saat kamar 0 (T22)',
        (tester) async {
      final provider = KosProvider(
        repository: _FakeKosRepository(() async => [
              _sampleKos(id: 'uuid-1', nama: 'Kos Melati', jumlahKamar: 3),
              _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', jumlahKamar: 0),
            ]),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      final tersediaText = tester.widget<Text>(find.text('Tersedia'));
      final penuhText = tester.widget<Text>(find.text('Penuh'));

      expect(tersediaText.style?.color, Colors.green.shade700);
      expect(penuhText.style?.color, Colors.red.shade700);

      final tersediaContainer = tester.widget<Container>(
        find.ancestor(
          of: find.text('Tersedia'),
          matching: find.byType(Container),
        ).first,
      );
      final penuhContainer = tester.widget<Container>(
        find.ancestor(
          of: find.text('Penuh'),
          matching: find.byType(Container),
        ).first,
      );

      expect(
        (tersediaContainer.decoration as BoxDecoration).color,
        Colors.green.shade50,
      );
      expect(
        (penuhContainer.decoration as BoxDecoration).color,
        Colors.red.shade50,
      );
    });
  });
}
