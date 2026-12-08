import 'package:flutter/foundation.dart';

import '../data/models/kos.dart';
import '../data/repositories/kos_repository.dart';

/// Provider state daftar kos untuk halaman utama (US01, US02, US03).
class KosProvider extends ChangeNotifier {
  final KosRepository _repository;

  KosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  List<Kos> _allItems = const [];
  String _areaQuery = '';
  int? _maxHarga;
  bool _isLoading = false;
  String? _errorMessage;

  /// Daftar kos yang ditampilkan setelah menerapkan filter area dan harga maksimal.
  List<Kos> get items {
    final query = _areaQuery.trim().toLowerCase();
    if (query.isEmpty && _maxHarga == null) return _allItems;
    return List.unmodifiable(
      _allItems.where((kos) {
        final matchesArea =
            query.isEmpty || kos.area.toLowerCase().contains(query);
        final matchesHarga = _maxHarga == null || kos.harga <= _maxHarga!;
        return matchesArea && matchesHarga;
      }),
    );
  }

  /// Kata kunci pencarian area yang sedang aktif.
  String get areaQuery => _areaQuery;

  /// Batas harga maksimal per bulan yang sedang aktif (`null` jika tidak disaring).
  int? get maxHarga => _maxHarga;

  /// Apakah ada filter pencarian atau harga yang sedang aktif.
  bool get isFiltered => _areaQuery.trim().isNotEmpty || _maxHarga != null;

  /// Apakah terdapat data kos yang berhasil dimuat (sebelum filter).
  bool get hasData => _allItems.isNotEmpty;

  /// Status proses pemuatan data.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir, bernilai `null` jika tidak ada error.
  String? get errorMessage => _errorMessage;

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
}
