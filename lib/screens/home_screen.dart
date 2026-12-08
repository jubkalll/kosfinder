// ignore: deprecated_member_use
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models/kos.dart';
import '../providers/kos_provider.dart';

/// Format angka integer menjadi string Rupiah dengan pemisah ribuan titik,
/// misalnya `800000` -> `'Rp800.000'`.
String formatRupiah(int nominal) {
  final isNegative = nominal < 0;
  final digits = nominal.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }

  return '${isNegative ? '-' : ''}Rp${buffer.toString()}';
}

/// Halaman utama pencari yang menampilkan daftar semua kos (US01, US02, US03, US04).
class HomeScreen extends StatefulWidget {
  final ValueChanged<Kos>? onTapKos;

  const HomeScreen({super.key, this.onTapKos});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<KosProvider>().areaQuery;
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KosProvider>().loadKos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showMaxHargaDialog(
    BuildContext context,
    int? currentMaxHarga,
  ) async {
    final provider = context.read<KosProvider>();
    final result = await showDialog<_MaxHargaResult>(
      context: context,
      builder: (_) => _MaxHargaDialog(initialMaxHarga: currentMaxHarga),
    );
    if (!mounted || result == null) return;
    provider.setMaxHarga(result.value);
  }

  Future<void> _showFasilitasDialog(
    BuildContext context,
    Set<String> currentSelected,
  ) async {
    final provider = context.read<KosProvider>();
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (_) => _FasilitasDialog(initialSelected: currentSelected),
    );
    if (!mounted || result == null) return;
    provider.setSelectedFasilitas(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
      ),
      body: Column(
        children: [
          _AreaSearchBar(
            controller: _searchController,
            onChanged: (value) =>
                context.read<KosProvider>().setAreaQuery(value),
            onClear: () {
              _searchController.clear();
              context.read<KosProvider>().setAreaQuery('');
            },
          ),
          Selector<KosProvider, ({int? maxHarga, Set<String> fasilitas})>(
            selector: (_, provider) => (
              maxHarga: provider.maxHarga,
              fasilitas: provider.selectedFasilitas,
            ),
            shouldRebuild: (prev, next) =>
                prev.maxHarga != next.maxHarga ||
                !setEquals(prev.fasilitas, next.fasilitas),
            builder: (context, filter, _) {
              return _FilterBar(
                maxHarga: filter.maxHarga,
                selectedFasilitas: filter.fasilitas,
                onTapMaxHarga: () =>
                    _showMaxHargaDialog(context, filter.maxHarga),
                onClearMaxHarga: () =>
                    context.read<KosProvider>().setMaxHarga(null),
                onTapFasilitas: () =>
                    _showFasilitasDialog(context, filter.fasilitas),
                onClearFasilitas: () =>
                    context.read<KosProvider>().setSelectedFasilitas(const []),
              );
            },
          ),
          Expanded(
            child: Consumer<KosProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && !provider.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.errorMessage != null) {
                  return _ErrorState(
                    message: provider.errorMessage!,
                    onRetry: provider.loadKos,
                  );
                }

                if (provider.items.isEmpty) {
                  final emptyMessage = provider.isFiltered
                      ? 'Tidak ada kos ditemukan'
                      : 'Belum ada kos tersedia';
                  return Center(
                    child: Text(emptyMessage),
                  );
                }

                return RefreshIndicator(
                  onRefresh: provider.loadKos,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final kos = provider.items[index];
                      return _KosCard(
                        kos: kos,
                        onTap: widget.onTapKos != null
                            ? () => widget.onTapKos!(kos)
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final int? maxHarga;
  final Set<String> selectedFasilitas;
  final VoidCallback onTapMaxHarga;
  final VoidCallback onClearMaxHarga;
  final VoidCallback onTapFasilitas;
  final VoidCallback onClearFasilitas;

  const _FilterBar({
    required this.maxHarga,
    required this.selectedFasilitas,
    required this.onTapMaxHarga,
    required this.onClearMaxHarga,
    required this.onTapFasilitas,
    required this.onClearFasilitas,
  });

  @override
  Widget build(BuildContext context) {
    final isHargaActive = maxHarga != null;
    final isFasilitasActive = selectedFasilitas.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InputChip(
              avatar: const Icon(Icons.payments_outlined, size: 18),
              label: Text(
                isHargaActive
                    ? 'Maks ${formatRupiah(maxHarga!)}'
                    : 'Harga maks',
              ),
              selected: isHargaActive,
              onPressed: onTapMaxHarga,
              onDeleted: isHargaActive ? onClearMaxHarga : null,
              deleteButtonTooltipMessage: 'Hapus filter harga',
            ),
            InputChip(
              avatar: const Icon(Icons.checklist_outlined, size: 18),
              label: Text(
                isFasilitasActive
                    ? 'Fasilitas (${selectedFasilitas.length})'
                    : 'Fasilitas',
              ),
              selected: isFasilitasActive,
              onPressed: onTapFasilitas,
              onDeleted: isFasilitasActive ? onClearFasilitas : null,
              deleteButtonTooltipMessage: 'Hapus filter fasilitas',
            ),
          ],
        ),
      ),
    );
  }
}

class _FasilitasDialog extends StatefulWidget {
  final Set<String> initialSelected;

  const _FasilitasDialog({required this.initialSelected});

  @override
  State<_FasilitasDialog> createState() => _FasilitasDialogState();
}

class _FasilitasDialogState extends State<_FasilitasDialog> {
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter Fasilitas'),
      content: SingleChildScrollView(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: daftarFasilitas.map((fasilitas) {
            return FilterChip(
              label: Text(fasilitas),
              selected: _selected.contains(fasilitas),
              onSelected: (isSelected) {
                setState(() {
                  if (isSelected) {
                    _selected.add(fasilitas);
                  } else {
                    _selected.remove(fasilitas);
                  }
                });
              },
            );
          }).toList(),
        ),
      ),
      actions: [
        if (widget.initialSelected.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.of(context).pop<Set<String>>(const {}),
            child: const Text('Reset'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop<Set<String>>(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pop<Set<String>>(Set<String>.unmodifiable(_selected)),
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}

class _MaxHargaResult {
  final int? value;

  const _MaxHargaResult.value(this.value);
  const _MaxHargaResult.clear() : value = null;
}

class _MaxHargaDialog extends StatefulWidget {
  final int? initialMaxHarga;

  const _MaxHargaDialog({this.initialMaxHarga});

  @override
  State<_MaxHargaDialog> createState() => _MaxHargaDialogState();
}

class _MaxHargaDialogState extends State<_MaxHargaDialog> {
  static const _presets = [500000, 1000000, 1500000, 2000000];

  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialMaxHarga?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      Navigator.of(context).pop<_MaxHargaResult>(const _MaxHargaResult.clear());
      return;
    }

    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      setState(() => _errorText = 'Masukkan angka harga yang valid');
      return;
    }

    final parsed = int.tryParse(digits);
    if (parsed == null) {
      setState(() => _errorText = 'Nominal harga terlalu besar');
      return;
    }

    Navigator.of(context).pop<_MaxHargaResult>(_MaxHargaResult.value(parsed));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter Harga Maksimal'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Harga maksimal per bulan',
                hintText: 'Contoh: 1000000',
                prefixText: 'Rp',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((nominal) {
                return ActionChip(
                  label: Text(formatRupiah(nominal)),
                  onPressed: () {
                    setState(() {
                      _errorText = null;
                      _controller.text = nominal.toString();
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.initialMaxHarga != null)
          TextButton(
            onPressed: () => Navigator.of(context)
                .pop<_MaxHargaResult>(const _MaxHargaResult.clear()),
            child: const Text('Reset'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop<_MaxHargaResult>(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}

class _AreaSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _AreaSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: 'Cari area atau alamat kos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Hapus pencarian',
                      onPressed: onClear,
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              isDense: true,
            ),
          );
        },
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  final Kos kos;
  final VoidCallback? onTap;

  const _KosCard({required this.kos, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.home_work_outlined,
                  size: 32,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            kos.nama,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _AvailabilityBadge(isPenuh: kos.isPenuh),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      kos.area,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${formatRupiah(kos.harga)}/bulan',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        if (!kos.isPenuh)
                          Text(
                            '${kos.jumlahKamar} kamar tersedia',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  final bool isPenuh;

  const _AvailabilityBadge({required this.isPenuh});

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        isPenuh ? Colors.red.shade50 : Colors.green.shade50;
    final borderColor =
        isPenuh ? Colors.red.shade200 : Colors.green.shade200;
    final textColor =
        isPenuh ? Colors.red.shade700 : Colors.green.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        isPenuh ? 'Penuh' : 'Tersedia',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
