import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/data/models/kos.dart';

void main() {
  // Data fixture lengkap yang digunakan di beberapa test.
  const fixtureJson = {
    'id': 'uuid-123',
    'owner_id': 'owner-uuid-456',
    'nama': 'Kos Melati',
    'area': 'Singaraja',
    'harga': 800000,
    'jumlah_kamar': 3,
    'fasilitas': ['Wi-Fi', 'AC', 'Kamar Mandi Dalam'],
    'deskripsi': 'Kos nyaman dekat kampus.',
    'no_whatsapp': '081234567890',
    'created_at': '2024-01-15T08:00:00.000Z',
    'updated_at': '2024-06-01T10:30:00.000Z',
  };

  group('Kos.fromJson', () {
    test('memetakan semua field dengan benar', () {
      final kos = Kos.fromJson(fixtureJson);

      expect(kos.id, 'uuid-123');
      expect(kos.ownerId, 'owner-uuid-456');
      expect(kos.nama, 'Kos Melati');
      expect(kos.area, 'Singaraja');
      expect(kos.harga, 800000);
      expect(kos.jumlahKamar, 3);
      expect(kos.fasilitas, ['Wi-Fi', 'AC', 'Kamar Mandi Dalam']);
      expect(kos.deskripsi, 'Kos nyaman dekat kampus.');
      expect(kos.noWhatsapp, '081234567890');
      expect(kos.createdAt, DateTime.parse('2024-01-15T08:00:00.000Z'));
      expect(kos.updatedAt, DateTime.parse('2024-06-01T10:30:00.000Z'));
    });

    test('deskripsi default ke string kosong jika null di JSON', () {
      final json = Map<String, dynamic>.from(fixtureJson)
        ..remove('deskripsi');
      final kos = Kos.fromJson(json);
      expect(kos.deskripsi, '');
    });

    test('created_at dan updated_at null jika tidak ada di JSON', () {
      final json = Map<String, dynamic>.from(fixtureJson)
        ..remove('created_at')
        ..remove('updated_at');
      final kos = Kos.fromJson(json);
      expect(kos.createdAt, isNull);
      expect(kos.updatedAt, isNull);
    });

    test('fasilitas bisa berupa list kosong', () {
      final json = Map<String, dynamic>.from(fixtureJson)
        ..['fasilitas'] = <String>[];
      final kos = Kos.fromJson(json);
      expect(kos.fasilitas, isEmpty);
    });
  });

  group('Kos.toJson', () {
    test('menghasilkan Map dengan semua field yang diperlukan', () {
      final kos = Kos.fromJson(fixtureJson);
      final json = kos.toJson();

      expect(json['owner_id'], 'owner-uuid-456');
      expect(json['nama'], 'Kos Melati');
      expect(json['area'], 'Singaraja');
      expect(json['harga'], 800000);
      expect(json['jumlah_kamar'], 3);
      expect(json['fasilitas'], ['Wi-Fi', 'AC', 'Kamar Mandi Dalam']);
      expect(json['deskripsi'], 'Kos nyaman dekat kampus.');
      expect(json['no_whatsapp'], '081234567890');
    });

    test('tidak menyertakan id, created_at, updated_at (diisi DB)', () {
      final kos = Kos.fromJson(fixtureJson);
      final json = kos.toJson();

      expect(json.containsKey('id'), isFalse);
      expect(json.containsKey('created_at'), isFalse);
      expect(json.containsKey('updated_at'), isFalse);
    });
  });

  group('Round-trip JSON ↔ Kos', () {
    test('fromJson → toJson mempertahankan semua nilai bisnis', () {
      final original = Kos.fromJson(fixtureJson);
      final roundTrip = Kos.fromJson({
        ...original.toJson(),
        'id': original.id,
        'created_at': fixtureJson['created_at'],
        'updated_at': fixtureJson['updated_at'],
      });

      expect(roundTrip.id, original.id);
      expect(roundTrip.ownerId, original.ownerId);
      expect(roundTrip.nama, original.nama);
      expect(roundTrip.area, original.area);
      expect(roundTrip.harga, original.harga);
      expect(roundTrip.jumlahKamar, original.jumlahKamar);
      expect(roundTrip.fasilitas, original.fasilitas);
      expect(roundTrip.deskripsi, original.deskripsi);
      expect(roundTrip.noWhatsapp, original.noWhatsapp);
    });
  });

  group('Kos.isPenuh', () {
    test('true jika jumlah_kamar == 0', () {
      final json = Map<String, dynamic>.from(fixtureJson)
        ..['jumlah_kamar'] = 0;
      expect(Kos.fromJson(json).isPenuh, isTrue);
    });

    test('false jika jumlah_kamar > 0', () {
      expect(Kos.fromJson(fixtureJson).isPenuh, isFalse);
    });
  });

  group('Kos equality', () {
    test('dua Kos dengan id sama dianggap sama', () {
      final a = Kos.fromJson(fixtureJson);
      final b = Kos.fromJson(fixtureJson);
      expect(a, equals(b));
    });

    test('dua Kos dengan id berbeda dianggap berbeda', () {
      final a = Kos.fromJson(fixtureJson);
      final b = Kos.fromJson({
        ...fixtureJson,
        'id': 'uuid-999',
      });
      expect(a, isNot(equals(b)));
    });
  });
}
