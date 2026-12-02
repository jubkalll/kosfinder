// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/screens/about_screen.dart';

void main() {
  group('AboutScreen', () {
    testWidgets('menampilkan NIM dan nama pemilik sesuai ketentuan (T07)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AboutScreen(),
        ),
      );

      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(find.text('KosFinder'), findsOneWidget);
      expect(
        find.text('2415051051 — Juberta Kalvarisman Waruwu'),
        findsOneWidget,
      );
    });
  });
}
