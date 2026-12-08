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
                return _MyKosCard(
                  kos: kos,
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

class _MyKosCard extends StatelessWidget {
  final Kos kos;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MyKosCard({
    required this.kos,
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
                  const SizedBox(height: 4),
                  Text(
                    kamarLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: kos.isPenuh
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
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
