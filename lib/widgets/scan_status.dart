import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'panel.dart';

/// Penjelasan dan tombol perbaikan saat scan terhalang. Kosong bila lancar.
class ScanStatus extends StatelessWidget {
  const ScanStatus({required this.service, super.key});

  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final issue = service.issue;
    final Widget content;
    if (issue != null) {
      content = _IssuePanel(issue: issue, onResolve: service.resolveIssue);
    } else if (service.throttledUntil != null || service.scanRejected) {
      content = _Message(
        icon: Icons.hourglass_bottom,
        color: context.colors.caution,
        text:
            'Android hanya mengizinkan 4 scan per 2 menit. Yang tampil adalah '
            'hasil terakhir, dan akan diperbarui otomatis.',
      );
    } else {
      return const SizedBox.shrink();
    }
    return Padding(padding: const EdgeInsets.only(bottom: 16), child: content);
  }
}

class _IssuePanel extends StatelessWidget {
  const _IssuePanel({required this.issue, required this.onResolve});

  final ScannerIssue issue;
  final Future<void> Function() onResolve;

  @override
  Widget build(BuildContext context) {
    final (text, action) = switch (issue) {
      ScannerIssue.permissionRequired => (
        'Izinkan lokasi supaya aplikasi bisa melihat WiFi di sekitar. Ini '
            'aturan dari Android. Lokasi kamu tidak disimpan atau dikirim.',
        'Izinkan lokasi',
      ),
      ScannerIssue.permissionBlocked => (
        'Izin lokasi diblokir. Buka setelan aplikasi, pilih Izin, lalu '
            'izinkan Lokasi.',
        'Buka setelan aplikasi',
      ),
      ScannerIssue.approximateLocation => (
        'Izin lokasi masih perkiraan. Aktifkan "Gunakan lokasi akurat" di '
            'setelan izin aplikasi.',
        'Buka setelan aplikasi',
      ),
      ScannerIssue.locationOff => (
        'Lokasi (GPS) mati, jadi Android menyembunyikan daftar WiFi.',
        'Nyalakan lokasi',
      ),
      ScannerIssue.wifiOff => (
        'WiFi mati. Nyalakan untuk melihat jaringan di sekitar.',
        'Buka setelan WiFi',
      ),
      ScannerIssue.unsupported => (
        'HP ini tidak mendukung scan WiFi dari aplikasi.',
        null,
      ),
      ScannerIssue.failed => (
        'Scan gagal. Matikan lalu nyalakan WiFi, kemudian coba lagi.',
        'Coba lagi',
      ),
    };

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Message(
            icon: Icons.warning_amber,
            color: context.colors.warning,
            text: text,
          ),
          if (action != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => unawaited(onResolve()),
              child: Text(action),
            ),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 12),
      Expanded(child: Text(text)),
    ],
  );
}
