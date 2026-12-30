import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';

/// Kontrol scan yang selalu ada di bawah layar, dekat ibu jari.
///
/// Garis di tepi atas terisi penuh saat scan otomatis berikutnya dimulai.
class ScanBar extends StatefulWidget {
  const ScanBar({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<ScanBar> createState() => _ScanBarState();
}

class _ScanBarState extends State<ScanBar> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    // Hanya bar ini yang digambar ulang tiap detik, bukan seluruh layar.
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final service = widget.service;
      final textTheme = Theme.of(context).textTheme;

      return Material(
        color: context.colors.panel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: _progress(service),
              minHeight: 2,
              backgroundColor: context.colors.grid,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _resultLabel(service),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _scheduleLabel(service),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: service.autoRefresh
                        ? 'Jeda scan otomatis'
                        : 'Lanjutkan scan otomatis',
                    icon: Icon(
                      service.autoRefresh ? Icons.pause : Icons.play_arrow,
                    ),
                    onPressed: () =>
                        service.setAutoRefresh(!service.autoRefresh),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: service.isScanning
                        ? null
                        : () => unawaited(service.scan(askPermission: true)),
                    child: const Text('Scan sekarang'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  static double? _progress(WifiScannerService service) {
    if (service.isScanning) return null;
    final next = service.nextScanAt;
    if (next == null) return 0;
    final remaining = _timeUntil(next).inMilliseconds;
    final total = WifiScannerService.autoInterval.inMilliseconds;
    return (1 - remaining / total).clamp(0.0, 1.0);
  }

  static String _resultLabel(WifiScannerService service) {
    if (service.isScanning) return 'Memindai...';
    final updated = service.lastUpdated;
    if (updated != null) {
      return 'Hasil ${_format(DateTime.now().difference(updated))} lalu';
    }
    return service.accessPoints.isEmpty ? 'Belum ada hasil' : 'Hasil lama';
  }

  static String _scheduleLabel(WifiScannerService service) {
    if (!service.autoRefresh) return 'Otomatis dijeda';
    final next = service.nextScanAt;
    if (next == null) return 'Otomatis aktif';
    return 'Scan lagi dalam ${_format(_timeUntil(next))}';
  }

  static Duration _timeUntil(DateTime time) {
    final remaining = time.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  static String _format(Duration duration) => duration.inMinutes > 0
      ? '${duration.inMinutes} mnt ${duration.inSeconds % 60} dtk'
      : '${duration.inSeconds} dtk';
}
