import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/room_reading.dart';
import '../models/wifi_ap.dart';
import '../services/connection_monitor.dart';
import '../services/room_log.dart';
import '../theme/app_theme.dart';
import 'panel.dart';
import 'signal_indicator.dart';

/// Membandingkan sinyal antar-ruangan untuk menemukan titik lemah.
class RoomLogCard extends StatelessWidget {
  const RoomLogCard({required this.log, required this.monitor, super.key});

  final RoomLog log;
  final ConnectionMonitor monitor;

  /// Jumlah pembacaan terakhir yang dirata-rata saat mencatat.
  static const _averageOver = 5;

  Future<void> _record(BuildContext context) async {
    final room = await showDialog<String>(
      context: context,
      builder: (_) => const _RoomNameDialog(),
    );
    // Dibaca setelah dialog ditutup supaya nilainya yang paling baru.
    final connection = monitor.connection;
    if (room == null || connection == null) return;

    final samples = monitor.samples;
    final recent = samples.sublist(math.max(0, samples.length - _averageOver));
    await log.add(
      RoomReading(
        room: room,
        ssid: connection.ssid ?? WifiAp.hiddenLabel,
        rssi: (recent.reduce((a, b) => a + b) / recent.length).round(),
        measuredAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([log, monitor]),
    builder: (context, _) {
      final connection = monitor.connection;
      final readings = log.readings;

      return Panel(
        title: 'Sinyal tiap ruangan',
        subtitle:
            'Berdiri diam 10 detik di satu ruangan, lalu catat. Ulangi di '
            'ruangan lain.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (readings.isNotEmpty) ...[
              Text(_conclusion(log.weakRooms)),
              const SizedBox(height: 8),
              for (final reading in readings)
                _RoomRow(
                  reading: reading,
                  onRemove: () => unawaited(log.remove(reading)),
                ),
              const SizedBox(height: 10),
            ],
            FilledButton(
              onPressed: connection == null
                  ? null
                  : () => unawaited(_record(context)),
              child: Text(
                connection == null
                    ? 'Sambungkan WiFi dulu'
                    : 'Catat di sini (${connection.rssi} dBm)',
              ),
            ),
          ],
        ),
      );
    },
  );

  static String _conclusion(List<RoomReading> weakRooms) {
    if (weakRooms.isEmpty) return 'Semua ruangan sinyalnya sudah nyaman.';
    final names = weakRooms.map((reading) => reading.room).join(', ');
    return 'Perlu diperkuat: $names. Pindahkan router lebih dekat atau '
        'tambah penguat sinyal.';
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.reading, required this.onRemove});

  final RoomReading reading;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SignalBars(level: reading.level),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reading.room,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${reading.level.label}, ${reading.ssid}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.colors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
      Text(
        '${reading.rssi} dBm',
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontFeatures: tabularFigures,
        ),
      ),
      IconButton(
        tooltip: 'Hapus ${reading.room}',
        icon: const Icon(Icons.close, size: 20),
        onPressed: onRemove,
      ),
    ],
  );
}

class _RoomNameDialog extends StatefulWidget {
  const _RoomNameDialog();

  @override
  State<_RoomNameDialog> createState() => _RoomNameDialogState();
}

class _RoomNameDialogState extends State<_RoomNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final room = _controller.text.trim();
    if (room.isNotEmpty) Navigator.pop(context, room);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Kamu di ruangan mana?'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 30,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(hintText: 'Misalnya: Kamar tidur'),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Catat')),
    ],
  );
}
