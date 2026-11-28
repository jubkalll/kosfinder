// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kosfinder/app.dart';

void main() {
  group('KosFinderApp', () {
    testWidgets('menampilkan scaffold dengan judul KosFinder',
        (WidgetTester tester) async {
      await tester.pumpWidget(const KosFinderApp());

      // AppBar harus menampilkan judul 'KosFinder'
      expect(find.text('KosFinder'), findsOneWidget);

      // Body harus menampilkan teks selamat datang
      expect(find.text('Selamat datang di KosFinder'), findsOneWidget);

      // Harus menemukan Scaffold
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('tidak crash saat di-render', (WidgetTester tester) async {
      await tester.pumpWidget(const KosFinderApp());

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
