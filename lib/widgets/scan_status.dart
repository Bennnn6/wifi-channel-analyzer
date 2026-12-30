import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'panel.dart';

/// Umur data, jadwal scan berikutnya, tombol Jeda/Lanjutkan, dan peringatan.
class ScanStatus extends StatefulWidget {
  const ScanStatus({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<ScanStatus> createState() => _ScanStatusState();
}

class _ScanStatusState extends State<ScanStatus> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    // Hanya widget ini yang digambar ulang tiap detik, bukan seluruh layar.
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final issue = service.issue;
    final warning = _throttleWarning(service);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_updatedLabel(service), style: textTheme.bodyMedium),
                  Text(
                    _scheduleLabel(service),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => service.setAutoRefresh(!service.autoRefresh),
              icon: Icon(service.autoRefresh ? Icons.pause : Icons.play_arrow),
              label: Text(service.autoRefresh ? 'Jeda' : 'Lanjutkan'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 2,
          child: service.isScanning ? const LinearProgressIndicator() : null,
        ),
        if (issue != null) ...[
          const SizedBox(height: 12),
          _IssuePanel(issue: issue, onResolve: service.resolveIssue),
        ] else if (warning != null) ...[
          const SizedBox(height: 12),
          _Message(
            icon: Icons.hourglass_bottom,
            color: AppColors.caution,
            text: warning,
          ),
        ],
      ],
    );
  }

  String _updatedLabel(WifiScannerService service) {
    if (service.isScanning) return 'Memindai jaringan sekitar...';
    final updated = service.lastUpdated;
    if (updated != null) {
      return 'Diperbarui ${_formatDuration(DateTime.now().difference(updated))}'
          ' lalu';
    }
    return service.accessPoints.isEmpty
        ? 'Belum ada hasil scan'
        : 'Hasil simpanan sistem Android';
  }

  String _scheduleLabel(WifiScannerService service) {
    if (!service.autoRefresh) return 'Auto-refresh dijeda';
    final next = service.nextScanAt;
    if (next == null) return 'Auto-refresh aktif';
    return 'Scan berikutnya ${_formatDuration(_timeUntil(next))} lagi';
  }

  String? _throttleWarning(WifiScannerService service) {
    final until = service.throttledUntil;
    if (until != null) {
      final remaining = _timeUntil(until);
      if (remaining == Duration.zero) return null;
      return 'Android membatasi 4 scan per 2 menit. Data di bawah adalah hasil '
          'terakhir. Scan baru bisa dimulai ${_formatDuration(remaining)} lagi.';
    }
    if (service.scanRejected) {
      return 'Android menolak scan baru, biasanya karena batas scan sistem. '
          'Data di bawah adalah hasil terakhir yang tersimpan.';
    }
    return null;
  }

  static Duration _timeUntil(DateTime time) {
    final remaining = time.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  static String _formatDuration(Duration duration) => duration.inMinutes > 0
      ? '${duration.inMinutes} menit ${duration.inSeconds % 60} detik'
      : '${duration.inSeconds} detik';
}

class _IssuePanel extends StatelessWidget {
  const _IssuePanel({required this.issue, required this.onResolve});

  final ScannerIssue issue;
  final Future<void> Function() onResolve;

  @override
  Widget build(BuildContext context) {
    final (text, action) = switch (issue) {
      ScannerIssue.permissionRequired => (
        'Android mewajibkan izin lokasi presisi untuk membaca hasil scan WiFi. '
            'Aplikasi ini tidak menyimpan atau mengirim lokasi.',
        'Beri izin',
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
        'Lokasi (GPS) mati, jadi Android tidak memberikan hasil scan WiFi.',
        'Aktifkan lokasi',
      ),
      ScannerIssue.wifiOff => (
        'WiFi mati. Nyalakan WiFi untuk memindai jaringan sekitar.',
        'Buka setelan WiFi',
      ),
      ScannerIssue.unsupported => (
        'Perangkat ini tidak mendukung scan WiFi dari aplikasi.',
        null,
      ),
      ScannerIssue.failed => (
        'Scan gagal dijalankan. Matikan lalu nyalakan WiFi, kemudian coba '
            'lagi.',
        'Coba lagi',
      ),
    };

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Message(
            icon: Icons.warning_amber,
            color: AppColors.warning,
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
      Expanded(
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );
}
