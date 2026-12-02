// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models/kos.dart';
import 'home_screen.dart';

/// Mengubah nomor WhatsApp ke format digit internasional tanpa tanda `+`
/// (misalnya `0812-3456-7890` -> `6281234567890`).
///
/// Mengembalikan `null` jika tidak ada digit sama sekali.
String? normalizeWhatsAppNumber(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('0')) {
    return '62${digits.substring(1)}';
  }
  return digits;
}

/// Membentuk URI `https://wa.me/<nomor>` dari nomor WhatsApp mentah.
///
/// Mengembalikan `null` jika nomor tidak mengandung digit yang valid.
Uri? buildWhatsAppUri(String noWhatsapp) {
  final normalized = normalizeWhatsAppNumber(noWhatsapp);
  if (normalized == null) return null;
  return Uri.https('wa.me', '/$normalized');
}

/// Halaman detail kos yang menampilkan seluruh informasi listing, status kamar,
/// tombol salin nomor WhatsApp, dan tautan `wa.me` (US05).
class KosDetailScreen extends StatelessWidget {
  final Kos kos;
  final Future<bool> Function(Uri uri)? onOpenWhatsApp;

  const KosDetailScreen({
    super.key,
    required this.kos,
    this.onOpenWhatsApp,
  });

  Future<void> _copyText(
    BuildContext context, {
    required String text,
    required String feedback,
  }) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(feedback)),
    );
  }

  Future<void> _handleOpenWhatsApp(BuildContext context, Uri waUri) async {
    if (onOpenWhatsApp != null) {
      final launched = await onOpenWhatsApp!(waUri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka tautan WhatsApp')),
        );
      }
      return;
    }

    await _copyText(
      context,
      text: waUri.toString(),
      feedback: 'Tautan WhatsApp disalin: $waUri',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kamarLabel =
        kos.isPenuh ? 'Penuh' : '${kos.jumlahKamar} kamar tersedia';
    final waUri = buildWhatsAppUri(kos.noWhatsapp);

    return Scaffold(
      appBar: AppBar(
        title: Text(kos.nama),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 180,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.home_work_outlined,
                size: 72,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              kos.nama,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    kos.area,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatRupiah(kos.harga)}/bulan',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Chip(
                  label: Text(
                    kamarLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: kos.isPenuh
                          ? theme.colorScheme.onErrorContainer
                          : theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  backgroundColor: kos.isPenuh
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.secondaryContainer,
                ),
              ],
            ),
            const Divider(height: 32),
            Text(
              'Fasilitas',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (kos.fasilitas.isEmpty)
              const Text('Tidak ada fasilitas tercantum')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kos.fasilitas
                    .map((item) => Chip(label: Text(item)))
                    .toList(),
              ),
            const SizedBox(height: 20),
            Text(
              'Deskripsi',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              kos.deskripsi.isNotEmpty
                  ? kos.deskripsi
                  : 'Tidak ada deskripsi',
              style: theme.textTheme.bodyMedium,
            ),
            const Divider(height: 32),
            Text(
              'Kontak Pemilik (WhatsApp)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              kos.noWhatsapp,
              style: theme.textTheme.titleMedium,
            ),
            if (waUri != null) ...[
              const SizedBox(height: 4),
              SelectableText(
                waUri.toString(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _copyText(
                      context,
                      text: kos.noWhatsapp,
                      feedback: 'Nomor WhatsApp disalin',
                    ),
                    icon: const Icon(Icons.copy),
                    label: const Text('Salin Nomor'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: waUri != null
                        ? () => _handleOpenWhatsApp(context, waUri)
                        : null,
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('Buka wa.me'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
