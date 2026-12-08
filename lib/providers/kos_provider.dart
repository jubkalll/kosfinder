import 'package:flutter/foundation.dart';

import '../data/models/kos.dart';
import '../data/repositories/kos_repository.dart';

/// Daftar tetap fasilitas kos yang tersedia untuk filter dan form (PRD §3).
const List<String> daftarFasilitas = [
  'Wi-Fi',
  'AC',
  'Kamar Mandi Dalam',
  'Kasur',
  'Lemari',
  'Parkir Motor',
];

/// Provider state daftar kos untuk halaman utama (US01, US02, US03, US04).
class KosProvider extends ChangeNotifier {
  final KosRepository _repository;

  KosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  List<Kos> _allItems = const [];
  String _areaQuery = '';
  int? _maxHarga;
  Set<String> _selectedFasilitas = const {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Kos> _myItems = const [];
  bool _isMyKosLoading = false;
  String? _myKosErrorMessage;
  final Set<String> _updatingKamarIds = {};

  /// Daftar kos yang ditampilkan setelah menerapkan filter area, harga, dan fasilitas.
  List<Kos> get items {
    final query = _areaQuery.trim().toLowerCase();
    if (query.isEmpty && _maxHarga == null && _selectedFasilitas.isEmpty) {
      return _allItems;
    }
    final requiredFasilitas =
        _selectedFasilitas.map((f) => f.toLowerCase()).toSet();
    return List.unmodifiable(
      _allItems.where((kos) {
        final matchesArea =
            query.isEmpty || kos.area.toLowerCase().contains(query);
        final matchesHarga = _maxHarga == null || kos.harga <= _maxHarga!;
        final kosFasilitas =
            kos.fasilitas.map((f) => f.trim().toLowerCase()).toSet();
        final matchesFasilitas = requiredFasilitas.isEmpty ||
            requiredFasilitas.every(kosFasilitas.contains);
        return matchesArea && matchesHarga && matchesFasilitas;
      }),
    );
  }

  /// Kata kunci pencarian area yang sedang aktif.
  String get areaQuery => _areaQuery;

  /// Batas harga maksimal per bulan yang sedang aktif (`null` jika tidak disaring).
  int? get maxHarga => _maxHarga;

  /// Kumpulan fasilitas yang dipilih untuk filter (logika AND).
  Set<String> get selectedFasilitas => _selectedFasilitas;

  /// Apakah ada filter pencarian, harga, atau fasilitas yang sedang aktif.
  bool get isFiltered =>
      _areaQuery.trim().isNotEmpty ||
      _maxHarga != null ||
      _selectedFasilitas.isNotEmpty;

  /// Apakah terdapat data kos yang berhasil dimuat (sebelum filter).
  bool get hasData => _allItems.isNotEmpty;

  /// Status proses pemuatan data.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir, bernilai `null` jika tidak ada error.
  String? get errorMessage => _errorMessage;

  /// Daftar kos milik pemilik yang sedang login.
  List<Kos> get myItems => _myItems;

  /// Apakah terdapat data kos milik pemilik yang berhasil dimuat.
  bool get hasMyKosData => _myItems.isNotEmpty;

  /// Status proses pemuatan daftar kos milik pemilik.
  bool get isMyKosLoading => _isMyKosLoading;

  /// Pesan error terakhir saat memuat daftar kos milik pemilik.
  String? get myKosErrorMessage => _myKosErrorMessage;

  /// Apakah jumlah kamar untuk kos dengan [id] sedang diperbarui.
  bool isUpdatingKamar(String id) => _updatingKamarIds.contains(id);

  /// Memperbarui kata kunci pencarian area (case-insensitive).
  void setAreaQuery(String query) {
    if (_areaQuery == query) return;
    _areaQuery = query;
    notifyListeners();
  }

  /// Memperbarui batas harga maksimal per bulan (`null` untuk menghapus filter).
  void setMaxHarga(int? maxHarga) {
    final normalized = (maxHarga != null && maxHarga < 0) ? null : maxHarga;
    if (_maxHarga == normalized) return;
    _maxHarga = normalized;
    notifyListeners();
  }

  /// Memperbarui daftar fasilitas yang dipilih untuk filter (logika AND).
  void setSelectedFasilitas(Iterable<String> fasilitas) {
    final normalized = Set<String>.unmodifiable(
      fasilitas.map((e) => e.trim()).where((e) => e.isNotEmpty),
    );
    if (setEquals(_selectedFasilitas, normalized)) return;
    _selectedFasilitas = normalized;
    notifyListeners();
  }

  /// Memuat semua daftar kos dari [KosRepository].
  ///
  /// Mengubah state ke loading lalu ke data (atau error jika gagal),
  /// dan memanggil [notifyListeners] di setiap transisi state.
  Future<void> loadKos() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchAll();
      _allItems = List.unmodifiable(result);
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar kos. Periksa koneksi internet Anda.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memuat daftar kos milik pemilik dengan [ownerId] dari [KosRepository].
  Future<void> loadMyKos(String ownerId) async {
    if (_isMyKosLoading) return;

    _isMyKosLoading = true;
    _myKosErrorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchByOwner(ownerId);
      _myItems = List.unmodifiable(result);
    } catch (_) {
      _myKosErrorMessage =
          'Gagal memuat daftar kos Anda. Periksa koneksi internet Anda.';
    } finally {
      _isMyKosLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui jumlah kamar tersedia pada kos dengan [id] melalui [KosRepository].
  ///
  /// Mengembalikan `true` jika berhasil dan memperbarui state lokal (`_myItems`
  /// dan `_allItems`), atau `false` jika [jumlahKamar] negatif, sedang diproses,
  /// atau gagal (mis. offline / ditolak RLS).
  Future<bool> updateJumlahKamar(String id, int jumlahKamar) async {
    if (jumlahKamar < 0 || _updatingKamarIds.contains(id)) {
      return false;
    }

    _updatingKamarIds.add(id);
    notifyListeners();

    try {
      final updated = await _repository.updateJumlahKamar(id, jumlahKamar);
      _myItems = List.unmodifiable(
        _myItems.map((kos) => kos.id == id ? updated : kos),
      );
      _allItems = List.unmodifiable(
        _allItems.map((kos) => kos.id == id ? updated : kos),
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      _updatingKamarIds.remove(id);
      notifyListeners();
    }
  }

  /// Menghapus listing kos dengan [id] melalui [KosRepository].
  ///
  /// Mengembalikan `true` jika berhasil (dan menghapus item dari state lokal),
  /// atau `false` jika gagal (mis. offline atau ditolak RLS).
  Future<bool> deleteKos(String id) async {
    try {
      await _repository.delete(id);
      _myItems = List.unmodifiable(
        _myItems.where((kos) => kos.id != id),
      );
      _allItems = List.unmodifiable(
        _allItems.where((kos) => kos.id != id),
      );
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
