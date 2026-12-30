import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../models/wifi_connection.dart';
import '../services/channel_advice.dart';
import '../services/connection_monitor.dart';
import '../theme/app_theme.dart';
import 'signal_indicator.dart';
import 'signal_trend_chart.dart';

/// Kesimpulan kondisi WiFi yang sedang dipakai, dalam bahasa sehari-hari.
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    required this.connection,
    required this.samples,
    required this.advice,
    super.key,
  });

  final WifiConnection connection;
  final List<int> samples;

  /// `null` bila jaringan ini belum ada di hasil scan.
  final ChannelAdvice? advice;

  @override
  Widget build(BuildContext context) {
    final advice = this.advice;
    final speed = connection.linkSpeedMbps;
    final muted = TextStyle(color: context.colors.textMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tersambung ke ${connection.ssid ?? WifiAp.hiddenLabel}',
          style: muted,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        ConnectionHeadline(
          'Sinyal ${connection.signalLevel.label.toLowerCase()}',
        ),
        const SizedBox(height: 10),
        SignalScale(rssi: connection.rssi),
        const SizedBox(height: 14),
        SignalTrendChart(
          samples: samples,
          capacity: ConnectionMonitor.maxSamples,
        ),
        const SizedBox(height: 6),
        Text(
          [
            '${connection.rssi} dBm',
            'channel ${connection.channel ?? '?'}',
            if (speed != null) 'kecepatan $speed Mbps',
          ].join(', '),
          style: muted,
        ),
        if (advice != null) ...[
          const SizedBox(height: 12),
          _AdviceRow(advice: advice),
        ],
      ],
    );
  }
}

/// Kalimat besar di bagian atas Ringkasan.
class ConnectionHeadline extends StatelessWidget {
  const ConnectionHeadline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
      fontSize: 28,
      height: 1.15,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _AdviceRow extends StatelessWidget {
  const _AdviceRow({required this.advice});

  final ChannelAdvice advice;

  @override
  Widget build(BuildContext context) {
    final keep = advice.verdict == ChannelVerdict.keep;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          keep ? Icons.check_circle_outline : Icons.swap_horiz,
          size: 20,
          color: keep ? context.colors.good : context.colors.highlightText,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(advice.message)),
      ],
    );
  }
}
