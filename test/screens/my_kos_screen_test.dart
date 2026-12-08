// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/data/repositories/auth_repository.dart';
import 'package:kosfinder/data/repositories/kos_repository.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository extends AuthRepository {
  Session? _session = Session(
    accessToken: 'token',
    tokenType: 'bearer',
    user: const User(
      id: 'user-1',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      email: 'pemilik@example.com',
      createdAt: '2026-01-01T00:00:00.000Z',
    ),
  );

  @override
  Session? get currentSession => _session;

  @override
  User? get currentUser => _session?.user;

  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();

  @override
  Future<void> logout() async {
    _session = null;
  }
}

class _FakeKosRepository extends KosRepository {
  final Future<List<Kos>> Function(String ownerId)? onFetchByOwner;
  final Future<Kos> Function(String id, int jumlahKamar)? onUpdateJumlahKamar;
  final Future<void> Function(String id)? onDelete;

  _FakeKosRepository({
    this.onFetchByOwner,
    this.onUpdateJumlahKamar,
    this.onDelete,
  });

  @override
  Future<List<Kos>> fetchAll() async => const [];

  @override
  Future<List<Kos>> fetchByOwner(String ownerId) async =>
      onFetchByOwner != null ? onFetchByOwner!(ownerId) : const [];

  @override
  Future<Kos> updateJumlahKamar(String id, int jumlahKamar) async =>
      onUpdateJumlahKamar != null
          ? onUpdateJumlahKamar!(id, jumlahKamar)
          : _sampleKos(id: id, jumlahKamar: jumlahKamar);

  @override
  Future<void> delete(String id) async {
    if (onDelete != null) {
      await onDelete!(id);
    }
  }
}

Kos _sampleKos({
  String id = 'uuid-1',
  String nama = 'Kos Melati',
  int jumlahKamar = 2,
}) {
  return Kos(
    id: id,
    ownerId: 'user-1',
    nama: nama,
    area: 'Singaraja',
    harga: 800000,
    jumlahKamar: jumlahKamar,
    fasilitas: const ['Wi-Fi', 'AC'],
    deskripsi: 'Dekat kampus.',
    noWhatsapp: '081234567890',
  );
}

void main() {
  group('MyKosScreen', () {
    testWidgets(
        'tap logout mengakhiri sesi dan kembali ke HomeScreen sebagai guest (US07-AC3)',
        (tester) async {
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );
      final kosProvider = KosProvider(repository: _FakeKosRepository());

      expect(authProvider.isAuthenticated, isTrue);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ],
          child: MaterialApp(
            initialRoute: '/my-kos',
            routes: {
              '/': (_) => const HomeScreen(),
              '/my-kos': (_) => const MyKosScreen(),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kos Saya'), findsOneWidget);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(authProvider.isGuest, isTrue);
      expect(authProvider.session, isNull);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(MyKosScreen), findsNothing);
    });

    testWidgets(
        'menampilkan daftar kos milik pemilik beserta tombol tambah, edit, hapus (T17)',
        (tester) async {
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );
      final kosProvider = KosProvider(
        repository: _FakeKosRepository(
          onFetchByOwner: (_) async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', jumlahKamar: 2),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar', jumlahKamar: 0),
          ],
        ),
      );

      var addTapped = false;
      Kos? editedKos;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ],
          child: MaterialApp(
            home: MyKosScreen(
              onAddKos: () => addTapped = true,
              onEditKos: (kos) => editedKos = kos,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Mawar'), findsOneWidget);
      expect(find.text('Rp800.000/bulan'), findsNWidgets(2));
      expect(find.text('2 kamar tersedia'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);

      expect(find.byTooltip('Tambah Kos'), findsOneWidget);
      expect(find.byTooltip('Edit'), findsNWidgets(2));
      expect(find.byTooltip('Hapus'), findsNWidgets(2));

      await tester.tap(find.byTooltip('Tambah Kos'));
      expect(addTapped, isTrue);

      await tester.tap(find.byTooltip('Edit').first);
      expect(editedKos?.id, 'uuid-1');
    });

    testWidgets(
        'tap hapus menampilkan dialog konfirmasi dan menghapus kos saat dikonfirmasi (T20, US10-AC1)',
        (tester) async {
      final deletedIds = <String>[];
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );
      final kosProvider = KosProvider(
        repository: _FakeKosRepository(
          onFetchByOwner: (_) async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati'),
            _sampleKos(id: 'uuid-2', nama: 'Kos Mawar'),
          ],
          onDelete: (id) async => deletedIds.add(id),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ],
          child: const MaterialApp(
            home: MyKosScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap hapus pada Kos Melati, lalu batalkan.
      await tester.tap(find.byTooltip('Hapus').first);
      await tester.pumpAndSettle();

      expect(find.text('Hapus Kos'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(deletedIds, isEmpty);
      expect(find.text('Kos Melati'), findsOneWidget);

      // Tap hapus lagi dan konfirmasi.
      await tester.tap(find.byTooltip('Hapus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(deletedIds, ['uuid-1']);
      expect(find.text('Kos Melati'), findsNothing);
      expect(find.text('Kos Mawar'), findsOneWidget);
    });

    testWidgets(
        'tap +/- dan input angka mengubah jumlah kamar secara instan, set 0 menampilkan Penuh (T21)',
        (tester) async {
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );
      final kosProvider = KosProvider(
        repository: _FakeKosRepository(
          onFetchByOwner: (_) async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', jumlahKamar: 1),
          ],
          onUpdateJumlahKamar: (id, jumlahKamar) async =>
              _sampleKos(id: id, nama: 'Kos Melati', jumlahKamar: jumlahKamar),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ],
          child: const MaterialApp(
            home: MyKosScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 kamar tersedia'), findsOneWidget);

      // Tap + -> 2 kamar tersedia
      await tester.tap(find.byTooltip('Tambah kamar'));
      await tester.pumpAndSettle();
      expect(find.text('2 kamar tersedia'), findsOneWidget);

      // Tap label kamar -> input angka 0 -> "Penuh"
      await tester.tap(find.text('2 kamar tersedia'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Jumlah Kamar'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '0');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsNothing);

      // Tombol kurang kamar nonaktif saat 0
      final decrementButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.remove_circle_outline),
          matching: find.byType(IconButton),
        ),
      );
      expect(decrementButton.onPressed, isNull);

      // Tap + dari 0 -> 1 kamar tersedia, lalu tap - -> kembali ke Penuh
      await tester.tap(find.byTooltip('Tambah kamar'));
      await tester.pumpAndSettle();
      expect(find.text('1 kamar tersedia'), findsOneWidget);

      await tester.tap(find.byTooltip('Kurangi kamar'));
      await tester.pumpAndSettle();
      expect(find.text('Penuh'), findsOneWidget);
    });

    testWidgets('menampilkan SnackBar error jika update jumlah kamar gagal (T21)',
        (tester) async {
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(),
        listenAuthChanges: false,
      );
      final kosProvider = KosProvider(
        repository: _FakeKosRepository(
          onFetchByOwner: (_) async => [
            _sampleKos(id: 'uuid-1', nama: 'Kos Melati', jumlahKamar: 2),
          ],
          onUpdateJumlahKamar: (_, _) async => throw Exception('Offline'),
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<KosProvider>.value(value: kosProvider),
          ],
          child: const MaterialApp(
            home: MyKosScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kurangi kamar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal memperbarui jumlah kamar'), findsOneWidget);
      expect(find.text('2 kamar tersedia'), findsOneWidget);
    });
  });
}
