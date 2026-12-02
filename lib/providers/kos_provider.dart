import 'package:flutter/foundation.dart';

import '../data/models/kos.dart';
import '../data/repositories/kos_repository.dart';

/// Provider state daftar kos untuk halaman utama (US01).
class KosProvider extends ChangeNotifier {
  final KosRepository _repository;

  KosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  List<Kos> _items = const [];
  bool _isLoading = false;
  String? _errorMessage;

  /// Daftar kos yang berhasil dimuat.
  List<Kos> get items => _items;

  /// Status proses pemuatan data.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir, bernilai `null` jika tidak ada error.
  String? get errorMessage => _errorMessage;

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
      _items = List.unmodifiable(result);
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar kos. Periksa koneksi internet Anda.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
