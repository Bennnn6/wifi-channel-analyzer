import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../services/channel_analyzer.dart';
import '../theme/app_theme.dart';

/// Jumlah AP per channel primer. Tahan sebuah batang untuk melihat detail.
class ChannelBarChart extends StatelessWidget {
  const ChannelBarChart({
    required this.analysis,
    required this.channels,
    super.key,
  });

  final BandAnalysis analysis;

  /// Nomor channel yang digambar, urut dari kiri.
  final List<int> channels;

  @override
  Widget build(BuildContext context) {
    final candidates = {for (final stat in analysis.ranking) stat.channel};
    final recommended = analysis.recommended.channel;
    final highest = analysis.busiest?.apCount ?? 0;
    final interval = math.max(1, (highest / 4).ceil()).toDouble();
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelSmall?.copyWith(
      color: AppColors.textMuted,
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
              const FlLine(color: AppColors.grid, strokeWidth: 1),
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
                            color: AppColors.highlightText,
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
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 180,
            getTooltipColor: (_) => AppColors.panelRaised,
            getTooltipItem: (group, _, _, _) => BarTooltipItem(
              _describe(analysis.statFor(group.x)),
              textTheme.bodySmall ?? const TextStyle(color: AppColors.text),
              textAlign: TextAlign.start,
            ),
          ),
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
                      ? AppColors.highlight
                      : candidates.contains(stat.channel)
                      ? AppColors.trace
                      : AppColors.traceMuted,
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

  static String _describe(ChannelStat stat) {
    final strongest = stat.strongestRssi;
    return [
      'Channel ${stat.channel}: ${stat.load.label}',
      '${stat.apCount} AP di channel ini',
      '${stat.overlapCount} AP overlap',
      if (strongest != null) 'Terkuat $strongest dBm',
    ].join('\n');
  }
}
