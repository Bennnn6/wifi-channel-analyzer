import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/network_device.dart';
import '../services/connection_monitor.dart';
import '../services/device_scanner.dart';
import '../services/device_settings.dart';
import '../theme/app_theme.dart';
import 'panel.dart';

/// Daftar perangkat yang memakai WiFi yang sama, dan jalan ke halaman router.
class DeviceListCard extends StatelessWidget {
  const DeviceListCard({
    required this.scanner,
    required this.monitor,
    super.key,
  });

  final DeviceScanner scanner;
  final ConnectionMonitor monitor;

  Future<void> _openRouterPage(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await const DeviceSettings().openRouterPage()) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Halaman router tidak bisa dibuka.')),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([scanner, monitor]),
    builder: (context, _) {
      final isConnected = monitor.connection != null;
      final devices = scanner.devices;
      final muted = TextStyle(color: context.colors.textMuted, fontSize: 13);

      return Panel(
        title: 'Siapa yang memakai WiFi ini?',
        subtitle: 'Cari perangkat di jaringan yang sama. Pakai di WiFi milikmu.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (scanner.isRunning) ...[
              LinearProgressIndicator(value: scanner.progress),
              const SizedBox(height: 14),
            ] else if (scanner.hasFailed) ...[
              const Text('Pencarian gagal. Pastikan HP tersambung ke WiFi.'),
              const SizedBox(height: 14),
            ] else if (devices != null) ...[
              Text(
                '${devices.length} perangkat ditemukan',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              for (final device in devices) _DeviceRow(device: device),
              const SizedBox(height: 8),
              Text(
                'Perangkat yang sedang tidur atau menolak dicari tidak muncul. '
                'Daftar lengkapnya ada di halaman router.',
                style: muted,
              ),
              const SizedBox(height: 14),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  onPressed: scanner.isRunning || !isConnected
                      ? null
                      : () => unawaited(scanner.run()),
                  child: Text(
                    !isConnected
                        ? 'Sambungkan WiFi dulu'
                        : scanner.isRunning
                        ? 'Mencari...'
                        : devices == null
                        ? 'Cari perangkat'
                        : 'Cari lagi',
                  ),
                ),
                TextButton(
                  onPressed: isConnected
                      ? () => unawaited(_openRouterPage(context))
                      : null,
                  child: const Text('Buka halaman router'),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.device});

  final NetworkDevice device;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(
          switch (device.kind) {
            DeviceKind.router => Icons.router_outlined,
            DeviceKind.thisPhone || DeviceKind.apple => Icons.smartphone,
            DeviceKind.computer => Icons.computer,
            DeviceKind.unknown => Icons.devices_other,
          },
          color: context.colors.trace,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                device.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (device.name != null)
                Text(
                  device.kind.label,
                  style: TextStyle(
                    color: context.colors.textMuted,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          device.address,
          style: TextStyle(
            color: context.colors.textMuted,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    ),
  );
}
