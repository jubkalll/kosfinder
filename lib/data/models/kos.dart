/// Model data untuk satu listing kos.
///
/// Kolom sesuai tabel `kos` di Supabase (lihat ARCHITECTURE.md §4).
class Kos {
  final String id;
  final String ownerId;
  final String nama;
  final String area;
  final int harga;
  final int jumlahKamar;
  final List<String> fasilitas;
  final String deskripsi;
  final String noWhatsapp;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Kos({
    required this.id,
    required this.ownerId,
    required this.nama,
    required this.area,
    required this.harga,
    required this.jumlahKamar,
    required this.fasilitas,
    required this.deskripsi,
    required this.noWhatsapp,
    this.createdAt,
    this.updatedAt,
  });

  /// Buat [Kos] dari Map JSON (respons Supabase).
  factory Kos.fromJson(Map<String, dynamic> json) {
    return Kos(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      nama: json['nama'] as String,
      area: json['area'] as String,
      harga: json['harga'] as int,
      jumlahKamar: json['jumlah_kamar'] as int,
      fasilitas: (json['fasilitas'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      deskripsi: json['deskripsi'] as String? ?? '',
      noWhatsapp: json['no_whatsapp'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Konversi ke Map JSON untuk dikirim ke Supabase (INSERT / UPDATE).
  ///
  /// `id`, `created_at`, dan `updated_at` tidak disertakan karena diisi
  /// otomatis oleh database.
  Map<String, dynamic> toJson() {
    return {
      'owner_id': ownerId,
      'nama': nama,
      'area': area,
      'harga': harga,
      'jumlah_kamar': jumlahKamar,
      'fasilitas': fasilitas,
      'deskripsi': deskripsi,
      'no_whatsapp': noWhatsapp,
    };
  }

  /// Apakah kos sudah penuh (tidak ada kamar tersedia).
  bool get isPenuh => jumlahKamar == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Kos && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Kos(id: $id, nama: $nama, area: $area)';
}
