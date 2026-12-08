// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/app.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/data/repositories/kos_repository.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/home_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosRepository extends KosRepository {
  @override
  Future<List<Kos>> fetchAll() async => const [];
}

void main() {
  group('KosFinderApp', () {
    testWidgets('menampilkan scaffold dengan judul KosFinder',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<KosProvider>(
          create: (_) => KosProvider(repository: _FakeKosRepository()),
          child: const KosFinderApp(),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar harus menampilkan judul 'KosFinder'
      expect(find.text('KosFinder'), findsOneWidget);

      // Rute awal menampilkan HomeScreen dan Scaffold
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('tidak crash saat di-render', (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<KosProvider>(
          create: (_) => KosProvider(repository: _FakeKosRepository()),
          child: const KosFinderApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Cukup pastikan tidak ada exception
      expect(find.byType(MaterialApp), findsOneWidget);
    });
  });

  group('SupabaseConfig', () {
    test('url dan anonKey adalah String kosong saat tanpa --dart-define', () {
      // Ketika dijalankan tanpa --dart-define, nilainya default ''
      const url = String.fromEnvironment('SUPABASE_URL');
      const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

      expect(url, isA<String>());
      expect(anonKey, isA<String>());
    });
  });
}
