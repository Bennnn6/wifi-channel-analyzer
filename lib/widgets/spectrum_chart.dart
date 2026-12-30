import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../theme/app_theme.dart';

/// Spektrum per AP: lebar bidang mengikuti lebar channel, tinggi mengikuti RSSI.
///
/// Semua AP memakai warna transparan yang sama, sehingga area yang bertumpuk
/// otomatis tampak lebih terang. Itulah penanda overlap-nya.
class SpectrumChart extends StatelessWidget {
  const SpectrumChart({
    required this.band,
    required this.accessPoints,
    required this.channelLabels,
    required this.selectedBssid,
    required this.onSelected,
    super.key,
  });

  static const _floorDbm = -100.0;
  static const _ceilingDbm = -20.0;

  /// Kemiringan sisi bidang, dalam satuan nomor channel (5 MHz).
  static const _edge = 0.4;

  final WifiBand band;
  final List<WifiAp> accessPoints;
  final Set<int> channelLabels;
  final String? selectedBssid;
  final ValueChanged<WifiAp?> onSelected;

  int get _baseMhz => band == WifiBand.ghz24 ? 2407 : 5000;

  double get _minX => band == WifiBand.ghz24 ? -2 : 32;

  double get _maxX => band == WifiBand.ghz24 ? 16 : 180;

  double _toAxis(double mhz) => (mhz - _baseMhz) / 5;

  @override
  Widget build(BuildContext context) {
    // Yang terpilih digambar terakhir supaya selalu berada paling depan.
    final ordered = [
      ...accessPoints.where((ap) => ap.bssid != selectedBssid),
      ...accessPoints.where((ap) => ap.bssid == selectedBssid),
    ];
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: AppColors.textMuted,
      fontFeatures: tabularFigures,
    );

    return LineChart(
      LineChartData(
        minX: _minX,
        maxX: _maxX,
        minY: _floorDbm,
        maxY: _ceilingDbm,
        clipData: const FlClipData.all(),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.grid, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: 20,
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
              interval: 1,
              getTitlesWidget: (value, meta) {
                final channel = value.round();
                if (!channelLabels.contains(channel)) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  child: Text('$channel', style: labelStyle),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: false,
          touchCallback: (event, response) {
            if (event is! FlTapUpEvent || response == null) return;
            onSelected(_apAt(response.touchChartCoordinate));
          },
        ),
        lineBarsData: [
          for (final ap in ordered)
            for (final span in ap.occupiedSpans)
              _buildTrace(ap, span, isSelected: ap.bssid == selectedBssid),
        ],
      ),
    );
  }

  LineChartBarData _buildTrace(
    WifiAp ap,
    FrequencySpan span, {
    required bool isSelected,
  }) {
    final color = isSelected ? AppColors.highlight : AppColors.trace;
    final start = _toAxis(span.startMhz);
    final end = _toAxis(span.endMhz);
    final top = ap.rssi.toDouble().clamp(_floorDbm, _ceilingDbm);

    return LineChartBarData(
      spots: [
        FlSpot(start, _floorDbm),
        FlSpot(start + _edge, top),
        FlSpot(end - _edge, top),
        FlSpot(end, _floorDbm),
      ],
      color: color.withValues(alpha: isSelected ? 1 : 0.75),
      barWidth: isSelected ? 2.5 : 1.5,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withValues(alpha: isSelected ? 0.35 : 0.12),
      ),
    );
  }

  /// AP yang garis atasnya paling dekat dengan titik ketukan.
  WifiAp? _apAt(Offset point) {
    WifiAp? nearest;
    for (final ap in accessPoints) {
      final covers = ap.occupiedSpans.any(
        (span) =>
            _toAxis(span.startMhz) <= point.dx &&
            point.dx <= _toAxis(span.endMhz),
      );
      if (!covers) continue;
      if (nearest == null ||
          (ap.rssi - point.dy).abs() < (nearest.rssi - point.dy).abs()) {
        nearest = ap;
      }
    }
    return nearest;
  }
}
