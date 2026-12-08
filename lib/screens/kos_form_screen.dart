// ignore: deprecated_member_use
import 'package:flutter/material.dart';
// ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/models/kos.dart';
import '../data/repositories/kos_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';

/// Halaman form untuk menambah atau mengedit listing kos (US08, US09).
class KosFormScreen extends StatefulWidget {
  /// Data kos awal untuk mode edit (`null` berarti mode tambah baru).
  final Kos? initialKos;

  /// ID pemilik yang akan disimpan sebagai `owner_id`.
  /// Jika `null`, akan dibaca dari [AuthProvider] atau [initialKos].
  final String? ownerId;

  /// Repository opsional untuk menyimpan data kos (berguna untuk pengujian).
  final KosRepository? repository;

  /// Callback opsional untuk menangani submit secara kustom (mis. pada test).
  final Future<Kos> Function(Kos kos)? onSubmit;

  /// Callback opsional yang dipanggil setelah listing berhasil disimpan.
  final ValueChanged<Kos>? onSaved;

  const KosFormScreen({
    super.key,
    this.initialKos,
    this.ownerId,
    this.repository,
    this.onSubmit,
    this.onSaved,
  });

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _areaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _jumlahKamarController = TextEditingController();
  final _noWhatsappController = TextEditingController();
  final _deskripsiController = TextEditingController();

  final Set<String> _selectedFasilitas = {};
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEditMode => widget.initialKos != null;

  @override
  void initState() {
    super.initState();
    final kos = widget.initialKos;
    if (kos != null) {
      _namaController.text = kos.nama;
      _areaController.text = kos.area;
      _hargaController.text = kos.harga.toString();
      _jumlahKamarController.text = kos.jumlahKamar.toString();
      _noWhatsappController.text = kos.noWhatsapp;
      _deskripsiController.text = kos.deskripsi;
      _selectedFasilitas.addAll(kos.fasilitas);
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _areaController.dispose();
    _hargaController.dispose();
    _jumlahKamarController.dispose();
    _noWhatsappController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  String? _resolveOwnerId() {
    if (widget.ownerId != null && widget.ownerId!.isNotEmpty) {
      return widget.ownerId;
    }
    try {
      final authOwnerId = context.read<AuthProvider>().user?.id;
      if (authOwnerId != null && authOwnerId.isNotEmpty) {
        return authOwnerId;
      }
    } catch (_) {
      // Abaikan jika AuthProvider tidak tersedia di widget tree.
    }
    return widget.initialKos?.ownerId;
  }

  String? _validateRequiredText(String? value, String fieldName) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldName wajib diisi';
    }
    return null;
  }

  String? _validateNonNegativeInt(String? value, String fieldName) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldName wajib diisi';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return '$fieldName harus berupa angka 0 atau lebih';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final ownerId = _resolveOwnerId();
    if (ownerId == null || ownerId.isEmpty) {
      setState(() {
        _errorMessage = 'Sesi pemilik tidak ditemukan. Silakan login ulang.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final kos = Kos(
      id: widget.initialKos?.id ?? '',
      ownerId: ownerId,
      nama: _namaController.text.trim(),
      area: _areaController.text.trim(),
      harga: int.parse(_hargaController.text.trim()),
      jumlahKamar: int.parse(_jumlahKamarController.text.trim()),
      fasilitas: daftarFasilitas.where(_selectedFasilitas.contains).toList(),
      deskripsi: _deskripsiController.text.trim(),
      noWhatsapp: _noWhatsappController.text.trim(),
      createdAt: widget.initialKos?.createdAt,
    );

    try {
      final repository = widget.repository ?? KosRepository();
      final savedKos = widget.onSubmit != null
          ? await widget.onSubmit!(kos)
          : (_isEditMode
              ? await repository.update(kos)
              : await repository.insert(kos));

      if (!mounted) return;

      await _refreshProviders(ownerId);
      if (!mounted) return;

      if (widget.onSaved != null) {
        widget.onSaved!(savedKos);
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(savedKos);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _isEditMode
            ? 'Gagal menyimpan perubahan kos. Periksa koneksi atau hak akses Anda.'
            : 'Gagal menyimpan kos. Periksa koneksi internet Anda.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _refreshProviders(String ownerId) async {
    try {
      final kosProvider = context.read<KosProvider>();
      await Future.wait([
        kosProvider.loadMyKos(ownerId),
        kosProvider.loadKos(),
      ]);
    } catch (_) {
      // Abaikan jika KosProvider tidak tersedia di widget tree (mis. saat unit test).
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Kos' : 'Tambah Kos'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _namaController,
                  textInputAction: TextInputAction.next,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kos',
                    hintText: 'Contoh: Kos Melati Singaraja',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateRequiredText(value, 'Nama kos'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _areaController,
                  textInputAction: TextInputAction.next,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Area / Alamat',
                    hintText: 'Contoh: Singaraja, Buleleng',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateRequiredText(value, 'Area / alamat'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _hargaController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Harga per Bulan (Rp)',
                    hintText: 'Contoh: 800000',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateNonNegativeInt(value, 'Harga per bulan'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _jumlahKamarController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah Kamar Tersedia',
                    hintText: 'Contoh: 3 (isi 0 jika Penuh)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateNonNegativeInt(value, 'Jumlah kamar'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _noWhatsappController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp',
                    hintText: 'Contoh: 081234567890 atau 6281234567890',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateRequiredText(value, 'Nomor WhatsApp'),
                ),
                const SizedBox(height: 16),
                FormField<Set<String>>(
                  initialValue: _selectedFasilitas,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Pilih minimal 1 fasilitas';
                    }
                    return null;
                  },
                  builder: (field) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fasilitas',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: daftarFasilitas.map((fasilitas) {
                            final selected =
                                _selectedFasilitas.contains(fasilitas);
                            return FilterChip(
                              label: Text(fasilitas),
                              selected: selected,
                              onSelected: _isSubmitting
                                  ? null
                                  : (isSelected) {
                                      setState(() {
                                        if (isSelected) {
                                          _selectedFasilitas.add(fasilitas);
                                        } else {
                                          _selectedFasilitas.remove(fasilitas);
                                        }
                                      });
                                      field.didChange(_selectedFasilitas);
                                    },
                            );
                          }).toList(),
                        ),
                        if (field.hasError) ...[
                          const SizedBox(height: 8),
                          Text(
                            field.errorText!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _deskripsiController,
                  maxLines: 3,
                  textInputAction: TextInputAction.newline,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (Opsional)',
                    hintText: 'Ceritakan informasi tambahan tentang kos Anda',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditMode ? 'Simpan Perubahan' : 'Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
