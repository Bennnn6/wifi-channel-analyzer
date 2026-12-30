import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../models/wifi_connection.dart';
import '../services/channel_advice.dart';
import '../services/connection_monitor.dart';
import '../theme/app_theme.dart';
import 'panel.dart';
import 'signal_indicator.dart';
import 'signal_trend_chart.dart';

/// Kondisi koneksi saat ini, sinyal langsung, dan saran untuk routernya.
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    required this.connection,
    required this.samples,
    required this.advice,
    super.key,
  });

  final WifiConnection connection;
  final List<int> samples;

  /// `null` bila AP ini belum ada di hasil scan.
  final ChannelAdvice? advice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = connection.signalLevel;
    final advice = this.advice;
    final speed = connection.linkSpeedMbps;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tersambung ke',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              SignalBars(level: level),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  connection.ssid ?? WifiAp.hiddenLabel,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${connection.rssi} dBm',
                style: textTheme.titleMedium?.copyWith(
                  fontFeatures: tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              level.label,
              'channel ${connection.channel ?? '?'}',
              if (speed != null) 'link $speed Mbps',
            ].join(', '),
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          SignalTrendChart(
            samples: samples,
            capacity: ConnectionMonitor.maxSamples,
          ),
          if (advice != null) ...[
            const SizedBox(height: 12),
            _AdviceRow(advice: advice),
          ],
        ],
      ),
    );
  }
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
          color: keep ? AppColors.good : AppColors.highlightText,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(advice.message)),
      ],
    );
  }
}
