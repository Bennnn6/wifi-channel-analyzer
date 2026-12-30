import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Grafik kecil naik turunnya RSSI. Data terbaru selalu di tepi kanan.
class SignalTrendChart extends StatelessWidget {
  const SignalTrendChart({
    required this.samples,
    required this.capacity,
    super.key,
  });

  /// RSSI minimum yang masih nyaman untuk video call.
  static const comfortableRssi = -67.0;
  static const _floorDbm = -95.0;
  static const _ceilingDbm = -25.0;

  final List<int> samples;

  /// Jumlah sampel yang memenuhi lebar grafik.
  final int capacity;

  @override
  Widget build(BuildContext context) {
    final caption = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.colors.textMuted);
    if (samples.length < 2) {
      return Text('Grafik muncul setelah ada dua data.', style: caption);
    }

    final lowest = samples.reduce(math.min);
    final highest = samples.reduce(math.max);
    final firstX = capacity - samples.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (capacity - 1).toDouble(),
              minY: _floorDbm,
              maxY: _ceilingDbm,
              clipData: const FlClipData.all(),
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              lineTouchData: const LineTouchData(enabled: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: comfortableRssi,
                    color: context.colors.traceMuted,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.bottomLeft,
                      padding: const EdgeInsets.only(top: 2),
                      style: caption,
                      labelResolver: (_) => 'Batas nyaman video call',
                    ),
                  ),
                ],
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (final (index, rssi) in samples.indexed)
                      FlSpot((firstX + index).toDouble(), rssi.toDouble()),
                  ],
                  color: context.colors.trace,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: context.colors.trace.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
            duration: Duration.zero,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Terendah $lowest dBm, tertinggi $highest dBm',
          style: caption,
        ),
      ],
    );
  }
}
