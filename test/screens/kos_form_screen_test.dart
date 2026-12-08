// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';

void main() {
  group('KosFormScreen', () {
    testWidgets(
        'submit dengan field kosong menampilkan validasi inline dan tidak menyimpan (T18, US08-AC2)',
        (tester) async {
      var submitted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: KosFormScreen(
            ownerId: 'owner-1',
            onSubmit: (kos) async {
              submitted = true;
              return kos;
            },
          ),
        ),
      );

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(submitted, isFalse);
      expect(find.text('Nama kos wajib diisi'), findsOneWidget);
      expect(find.text('Area / alamat wajib diisi'), findsOneWidget);
      expect(find.text('Harga per bulan wajib diisi'), findsOneWidget);
      expect(find.text('Jumlah kamar wajib diisi'), findsOneWidget);
      expect(find.text('Nomor WhatsApp wajib diisi'), findsOneWidget);
      expect(find.text('Pilih minimal 1 fasilitas'), findsOneWidget);
    });

    testWidgets(
        'submit lengkap menyimpan kos dengan owner_id dan memanggil onSaved (T18, US08-AC1)',
        (tester) async {
      Kos? submittedKos;
      Kos? savedKos;

      await tester.pumpWidget(
        MaterialApp(
          home: KosFormScreen(
            ownerId: 'owner-1',
            onSubmit: (kos) async {
              submittedKos = kos;
              return Kos(
                id: 'uuid-new',
                ownerId: kos.ownerId,
                nama: kos.nama,
                area: kos.area,
                harga: kos.harga,
                jumlahKamar: kos.jumlahKamar,
                fasilitas: kos.fasilitas,
                deskripsi: kos.deskripsi,
                noWhatsapp: kos.noWhatsapp,
              );
            },
            onSaved: (kos) => savedKos = kos,
          ),
        ),
      );

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'), 'Kos Cendana');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Area / Alamat'), 'Singaraja');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '900000');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'), '4');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp'), '081234567890');

      await tester.ensureVisible(find.text('Wi-Fi'));
      await tester.tap(find.text('Wi-Fi'));
      await tester.tap(find.text('AC'));

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(submittedKos, isNotNull);
      expect(submittedKos!.ownerId, 'owner-1');
      expect(submittedKos!.nama, 'Kos Cendana');
      expect(submittedKos!.area, 'Singaraja');
      expect(submittedKos!.harga, 900000);
      expect(submittedKos!.jumlahKamar, 4);
      expect(submittedKos!.fasilitas, ['Wi-Fi', 'AC']);
      expect(submittedKos!.noWhatsapp, '081234567890');
      expect(savedKos?.id, 'uuid-new');
    });

    testWidgets(
        'error saat submit menampilkan pesan error dan mempertahankan input form (T18, US08-AC3)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: KosFormScreen(
            ownerId: 'owner-1',
            onSubmit: (_) async => throw Exception('Offline'),
          ),
        ),
      );

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'), 'Kos Offline');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Area / Alamat'), 'Buleleng');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga per Bulan (Rp)'), '750000');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Jumlah Kamar Tersedia'), '2');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nomor WhatsApp'), '081234567890');

      await tester.ensureVisible(find.text('Wi-Fi'));
      await tester.tap(find.text('Wi-Fi'));

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal menyimpan kos'), findsOneWidget);
      expect(find.text('Kos Offline'), findsOneWidget);
      expect(find.text('Buleleng'), findsOneWidget);
    });

    testWidgets(
        'mode edit melakukan pre-fill data lama dan menyimpan perubahan (T19, US09-AC1)',
        (tester) async {
      const existing = Kos(
        id: 'uuid-1',
        ownerId: 'owner-1',
        nama: 'Kos Melati',
        area: 'Singaraja',
        harga: 800000,
        jumlahKamar: 3,
        fasilitas: ['Wi-Fi', 'Kasur'],
        deskripsi: 'Dekat kampus',
        noWhatsapp: '081234567890',
      );

      Kos? updatedKos;

      await tester.pumpWidget(
        MaterialApp(
          home: KosFormScreen(
            initialKos: existing,
            onSubmit: (kos) async {
              updatedKos = kos;
              return kos;
            },
          ),
        ),
      );

      expect(find.text('Edit Kos'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Singaraja'), findsOneWidget);
      expect(find.text('800000'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);
      expect(find.text('Dekat kampus'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kos'), 'Kos Melati Baru');

      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(updatedKos, isNotNull);
      expect(updatedKos!.id, 'uuid-1');
      expect(updatedKos!.ownerId, 'owner-1');
      expect(updatedKos!.nama, 'Kos Melati Baru');
      expect(updatedKos!.fasilitas, ['Wi-Fi', 'Kasur']);
    });
  });
}
