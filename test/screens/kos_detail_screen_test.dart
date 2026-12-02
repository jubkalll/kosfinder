// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';

Kos _sampleKos({
  int jumlahKamar = 3,
  List<String> fasilitas = const ['Wi-Fi', 'AC', 'Kamar Mandi Dalam'],
  String deskripsi = 'Kos nyaman dekat kampus.',
  String noWhatsapp = '081234567890',
}) {
  return Kos(
    id: 'uuid-1',
    ownerId: 'owner-1',
    nama: 'Kos Melati',
    area: 'Jl. Ahmad Yani, Singaraja',
    harga: 800000,
    jumlahKamar: jumlahKamar,
    fasilitas: fasilitas,
    deskripsi: deskripsi,
    noWhatsapp: noWhatsapp,
  );
}

void main() {
  group('WhatsApp URI helpers', () {
    test('normalizeWhatsAppNumber mengubah awalan 0 menjadi 62', () {
      expect(normalizeWhatsAppNumber('081234567890'), '6281234567890');
      expect(normalizeWhatsAppNumber('+62 812-3456-7890'), '6281234567890');
      expect(normalizeWhatsAppNumber('6281234567890'), '6281234567890');
      expect(normalizeWhatsAppNumber('---'), isNull);
    });

    test('buildWhatsAppUri membentuk link wa.me yang valid', () {
      expect(
        buildWhatsAppUri('081234567890').toString(),
        'https://wa.me/6281234567890',
      );
      expect(buildWhatsAppUri(''), isNull);
    });
  });

  group('KosDetailScreen', () {
    testWidgets(
        'menampilkan seluruh info kos, tombol salin, dan link wa.me (US05-AC1)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KosDetailScreen(kos: _sampleKos()),
        ),
      );

      expect(find.byIcon(Icons.home_work_outlined), findsOneWidget);
      expect(find.text('Kos Melati'), findsNWidgets(2)); // AppBar + body
      expect(find.text('Jl. Ahmad Yani, Singaraja'), findsOneWidget);
      expect(find.text('Rp800.000/bulan'), findsOneWidget);
      expect(find.text('3 kamar tersedia'), findsOneWidget);
      expect(find.text('Wi-Fi'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Kamar Mandi Dalam'), findsOneWidget);
      expect(find.text('Kos nyaman dekat kampus.'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('https://wa.me/6281234567890'), findsOneWidget);
      expect(find.text('Salin Nomor'), findsOneWidget);
      expect(find.text('Buka wa.me'), findsOneWidget);
    });

    testWidgets('menampilkan label "Penuh" saat jumlah_kamar = 0 (US05-AC2)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KosDetailScreen(kos: _sampleKos(jumlahKamar: 0)),
        ),
      );

      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsNothing);
    });

    testWidgets('menampilkan fallback ketika fasilitas dan deskripsi kosong',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KosDetailScreen(
            kos: _sampleKos(fasilitas: const [], deskripsi: ''),
          ),
        ),
      );

      expect(find.text('Tidak ada fasilitas tercantum'), findsOneWidget);
      expect(find.text('Tidak ada deskripsi'), findsOneWidget);
    });

    testWidgets('tombol Salin Nomor menyalin nomor ke clipboard dan tampil SnackBar',
        (WidgetTester tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: KosDetailScreen(kos: _sampleKos(noWhatsapp: '081234567890')),
        ),
      );

      final copyButton = find.text('Salin Nomor');
      await tester.ensureVisible(copyButton);
      await tester.pumpAndSettle();
      await tester.tap(copyButton);
      await tester.pump();

      expect(copiedText, '081234567890');
      expect(find.text('Nomor WhatsApp disalin'), findsOneWidget);
    });

    testWidgets('tombol Buka wa.me memanggil callback onOpenWhatsApp dengan Uri wa.me',
        (WidgetTester tester) async {
      Uri? openedUri;

      await tester.pumpWidget(
        MaterialApp(
          home: KosDetailScreen(
            kos: _sampleKos(noWhatsapp: '081234567890'),
            onOpenWhatsApp: (uri) async {
              openedUri = uri;
              return true;
            },
          ),
        ),
      );

      final waButton = find.text('Buka wa.me');
      await tester.ensureVisible(waButton);
      await tester.pumpAndSettle();
      await tester.tap(waButton);
      await tester.pump();

      expect(openedUri.toString(), 'https://wa.me/6281234567890');
    });
  });
}
