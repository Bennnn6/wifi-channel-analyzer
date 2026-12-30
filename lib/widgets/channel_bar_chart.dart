import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../services/channel_analyzer.dart';
import '../theme/app_theme.dart';

/// Jumlah jaringan per channel primer. Ketuk sebuah batang untuk detailnya.
class ChannelBarChart extends StatelessWidget {
  const ChannelBarChart({
    required this.analysis,
    required this.channels,
    required this.selectedChannel,
    required this.onSelected,
    super.key,
  });

  final BandAnalysis analysis;

  /// Nomor channel yang digambar, urut dari kiri.
  final List<int> channels;
  final int? selectedChannel;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final candidates = {for (final stat in analysis.ranking) stat.channel};
    final recommended = analysis.recommended.channel;
    final highest = analysis.busiest?.apCount ?? 0;
    final interval = math.max(1, (highest / 4).ceil()).toDouble();
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.colors.textMuted,
      fontFeatures: tabularFigures,
    );

    return BarChart(
      BarChartData(
        minY: 0,
        // Ruang kosong satu interval di atas agar batang tidak mentok.
        maxY: (highest / interval).ceil() * interval + interval,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: context.colors.grid, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: interval,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text('${value.toInt()}', style: labelStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final channel = value.toInt();
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    '$channel',
                    style: channel == recommended
                        ? labelStyle?.copyWith(
                            color: context.colors.highlightText,
                            fontWeight: FontWeight.w700,
                          )
                        : labelStyle,
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          handleBuiltInTouches: false,
          touchExtraThreshold: const EdgeInsets.all(10),
          touchCallback: (event, response) {
            if (event is! FlTapUpEvent) return;
            onSelected(response?.spot?.touchedBarGroup.x);
          },
        ),
        barGroups: [
          for (final stat in channels.map(analysis.statFor))
            BarChartGroupData(
              x: stat.channel,
              barRods: [
                BarChartRodData(
                  toY: stat.apCount.toDouble(),
                  width: 14,
                  color: stat.channel == recommended
                      ? context.colors.highlight
                      : candidates.contains(stat.channel)
                      ? context.colors.trace
                      : context.colors.traceMuted,
                  borderSide: stat.channel == selectedChannel
                      ? BorderSide(color: context.colors.text, width: 2)
                      : BorderSide.none,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
