// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import 'home_screen.dart';

/// Halaman daftar kos milik pemilik yang sedang login (US07, US08, US09, US10).
class MyKosScreen extends StatefulWidget {
  /// Callback opsional yang dipanggil setelah logout berhasil.
  final VoidCallback? onLogout;

  /// Callback opsional untuk membuka halaman About.
  final VoidCallback? onTapAbout;

  /// Callback opsional untuk membuka form tambah kos.
  final VoidCallback? onAddKos;

  /// Callback opsional untuk membuka form edit kos.
  final ValueChanged<Kos>? onEditKos;

  /// Callback opsional untuk menghapus kos.
  final ValueChanged<Kos>? onDeleteKos;

  const MyKosScreen({
    super.key,
    this.onLogout,
    this.onTapAbout,
    this.onAddKos,
    this.onEditKos,
    this.onDeleteKos,
  });

  @override
  State<MyKosScreen> createState() => _MyKosScreenState();
}

class _MyKosScreenState extends State<MyKosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadOwnerKos();
    });
  }

  Future<void> _loadOwnerKos() async {
    final ownerId = context.read<AuthProvider>().user?.id;
    if (ownerId == null || ownerId.isEmpty) return;
    await context.read<KosProvider>().loadMyKos(ownerId);
  }

  Future<void> _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.logout();

    if (!mounted) return;

    if (widget.onLogout != null) {
      widget.onLogout!();
    } else {
      await Navigator.of(context).pushNamedAndRemoveUntil(
        '/',
        (route) => false,
      );
    }
  }

  void _handleAddKos() {
    if (widget.onAddKos != null) {
      widget.onAddKos!();
    }
  }

  void _handleEditKos(Kos kos) {
    if (widget.onEditKos != null) {
      widget.onEditKos!(kos);
    }
  }

  Future<void> _handleUpdateKamar(Kos kos, int newJumlahKamar) async {
    if (newJumlahKamar < 0) return;

    final success = await context
        .read<KosProvider>()
        .updateJumlahKamar(kos.id, newJumlahKamar);
    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal memperbarui jumlah kamar. Periksa koneksi atau hak akses Anda.',
          ),
        ),
      );
    }
  }

  Future<void> _handleInputKamar(Kos kos) async {
    final newJumlah = await showDialog<int>(
      context: context,
      builder: (_) => _InputKamarDialog(initialJumlahKamar: kos.jumlahKamar),
    );

    if (!mounted || newJumlah == null || newJumlah == kos.jumlahKamar) return;
    await _handleUpdateKamar(kos, newJumlah);
  }

  Future<void> _handleDeleteKos(Kos kos) async {
    if (widget.onDeleteKos != null) {
      widget.onDeleteKos!(kos);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Kos'),
          content: Text(
            'Yakin ingin menghapus "${kos.nama}"? Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final success = await context.read<KosProvider>().deleteKos(kos.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? '"${kos.nama}" berhasil dihapus'
              : 'Gagal menghapus kos. Periksa koneksi atau hak akses Anda.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kos Saya'),
        actions: [
          IconButton(
            onPressed: authProvider.isLoading
                ? null
                : () {
                    if (widget.onTapAbout != null) {
                      widget.onTapAbout!();
                    } else {
                      Navigator.of(context).pushNamed('/about');
                    }
                  },
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
          ),
          IconButton(
            onPressed: authProvider.isLoading ? null : _handleLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Consumer<KosProvider>(
        builder: (context, kosProvider, _) {
          if (kosProvider.isMyKosLoading && !kosProvider.hasMyKosData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (kosProvider.myKosErrorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      kosProvider.myKosErrorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadOwnerKos,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (kosProvider.myItems.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.home_work_outlined, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada kos yang Anda tambahkan',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tekan tombol + untuk menambah listing kos baru.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadOwnerKos,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: kosProvider.myItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final kos = kosProvider.myItems[index];
                final isUpdatingKamar = kosProvider.isUpdatingKamar(kos.id);
                return _MyKosCard(
                  kos: kos,
                  isUpdatingKamar: isUpdatingKamar,
                  onDecrementKamar: () =>
                      _handleUpdateKamar(kos, kos.jumlahKamar - 1),
                  onIncrementKamar: () =>
                      _handleUpdateKamar(kos, kos.jumlahKamar + 1),
                  onTapKamar: () => _handleInputKamar(kos),
                  onEdit: () => _handleEditKos(kos),
                  onDelete: () => _handleDeleteKos(kos),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _handleAddKos,
        tooltip: 'Tambah Kos',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _InputKamarDialog extends StatefulWidget {
  final int initialJumlahKamar;

  const _InputKamarDialog({required this.initialJumlahKamar});

  @override
  State<_InputKamarDialog> createState() => _InputKamarDialogState();
}

class _InputKamarDialogState extends State<_InputKamarDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialJumlahKamar}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Jumlah Kamar'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Jumlah kamar tersedia',
            hintText: '0 untuk status Penuh',
          ),
          validator: (value) {
            final parsed = int.tryParse((value ?? '').trim());
            if (parsed == null || parsed < 0) {
              return 'Masukkan angka minimal 0';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            final parsed = int.parse(_controller.text.trim());
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _MyKosCard extends StatelessWidget {
  final Kos kos;
  final bool isUpdatingKamar;
  final VoidCallback onDecrementKamar;
  final VoidCallback onIncrementKamar;
  final VoidCallback onTapKamar;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MyKosCard({
    required this.kos,
    required this.isUpdatingKamar,
    required this.onDecrementKamar,
    required this.onIncrementKamar,
    required this.onTapKamar,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kamarLabel =
        kos.isPenuh ? 'Penuh' : '${kos.jumlahKamar} kamar tersedia';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.home_work_outlined,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kos.nama,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    kos.area,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatRupiah(kos.harga)}/bulan',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        onPressed: isUpdatingKamar || kos.jumlahKamar <= 0
                            ? null
                            : onDecrementKamar,
                        icon: const Icon(Icons.remove_circle_outline),
                        tooltip: 'Kurangi kamar',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: isUpdatingKamar ? null : onTapKamar,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            kamarLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: kos.isPenuh
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: isUpdatingKamar ? null : onIncrementKamar,
                        icon: const Icon(Icons.add_circle_outline),
                        tooltip: 'Tambah kamar',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                      if (isUpdatingKamar) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Hapus',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
