import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../theme/app_theme.dart';
import 'spectrum_axis.dart';

/// Spektrum per AP: lebar bidang mengikuti lebar channel, tinggi mengikuti RSSI.
///
/// Bidangnya transparan, sehingga area yang bertumpuk otomatis lebih terang.
/// Nama jaringan ditulis di atas bidangnya selama tidak saling menutupi.
class SpectrumChart extends StatelessWidget {
  const SpectrumChart({
    required this.axis,
    required this.accessPoints,
    required this.ownBssids,
    required this.selectedBssid,
    required this.onSelected,
    super.key,
  });

  static const _floorDbm = -100.0;
  static const _ceilingDbm = -20.0;
  static const _leftTitleWidth = 36.0;
  static const _bottomTitleHeight = 28.0;

  /// Kemiringan sisi bidang, dalam satuan nomor channel (5 MHz).
  static const _edge = 0.4;

  final SpectrumAxis axis;
  /// Urut dari sinyal terkuat, supaya nama yang kuat ditulis lebih dulu.
  final List<WifiAp> accessPoints;

  /// Jaringan milik pengguna, diberi warna tersendiri.
  final Set<String> ownBssids;
  final String? selectedBssid;
  final ValueChanged<WifiAp?> onSelected;

  @override
  Widget build(BuildContext context) {
    // Yang terpilih digambar terakhir supaya selalu berada paling depan.
    final ordered = [
      ...accessPoints.where((ap) => ap.bssid != selectedBssid),
      ...accessPoints.where((ap) => ap.bssid == selectedBssid),
    ];
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.colors.textMuted,
      fontFeatures: tabularFigures,
    );

    final chart = LineChart(
      LineChartData(
        minX: 0,
        maxX: axis.length.toDouble(),
        minY: _floorDbm,
        maxY: _ceilingDbm,
        clipData: const FlClipData.all(),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 20,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: context.colors.grid, strokeWidth: 1),
        ),
        // Garis putus-putus menandai channel yang dilompati.
        extraLinesData: ExtraLinesData(
          verticalLines: [
            for (final x in axis.breaks)
              VerticalLine(
                x: x.toDouble(),
                color: context.colors.traceMuted,
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _leftTitleWidth,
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
              reservedSize: _bottomTitleHeight,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final channel = axis.labels[value.round()];
                if (channel == null) return const SizedBox.shrink();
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
              _buildTrace(
                context.colors,
                ap,
                span,
                isSelected: ap.bssid == selectedBssid,
              ),
        ],
      ),
    );

    return Stack(
      children: [
        chart,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _NamePainter(
                axis: axis,
                accessPoints: accessPoints,
                style: DefaultTextStyle.of(
                  context,
                ).style.copyWith(fontSize: 12, height: 1.1),
                backdrop: context.colors.panel.withValues(alpha: 0.75),
              ),
            ),
          ),
        ),
      ],
    );
  }

  LineChartBarData _buildTrace(
    AppColors colors,
    WifiAp ap,
    FrequencySpan span, {
    required bool isSelected,
  }) {
    final color = isSelected
        ? colors.highlight
        : ownBssids.contains(ap.bssid)
        ? colors.own
        : colors.trace;
    final start = axis.position(span.startMhz);
    final end = axis.position(span.endMhz);
    final top = ap.rssi.toDouble().clamp(_floorDbm, _ceilingDbm);

    return LineChartBarData(
      spots: [
        FlSpot(start, _floorDbm),
        FlSpot(start + _edge, top),
        FlSpot(end - _edge, top),
        FlSpot(end, _floorDbm),
      ],
      color: color.withValues(alpha: isSelected ? 1 : 0.85),
      barWidth: isSelected ? 2.5 : 1.5,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withValues(alpha: isSelected ? 0.35 : 0.16),
      ),
    );
  }

  /// AP yang garis atasnya paling dekat dengan titik ketukan.
  WifiAp? _apAt(Offset point) {
    WifiAp? nearest;
    for (final ap in accessPoints) {
      final covers = ap.occupiedSpans.any(
        (span) =>
            axis.position(span.startMhz) <= point.dx &&
            point.dx <= axis.position(span.endMhz),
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

/// Menulis nama jaringan di atas bidangnya.
///
/// Bila dua nama bertabrakan, hanya yang sinyalnya lebih kuat yang ditulis,
/// ditambah "+1" sebagai tanda ada jaringan lain di tempat yang sama.
class _NamePainter extends CustomPainter {
  const _NamePainter({
    required this.axis,
    required this.accessPoints,
    required this.style,
    required this.backdrop,
  });

  static const _maxNameWidth = 96.0;

  final SpectrumAxis axis;
  final List<WifiAp> accessPoints;
  final TextStyle style;

  /// Warna di belakang tulisan supaya tetap terbaca di atas garis grafik.
  final Color backdrop;

  @override
  void paint(Canvas canvas, Size size) {
    final labels = <_NameLabel>[];
    for (final ap in accessPoints) {
      final anchor = _anchorOf(ap, size);
      final area = _place(ap.displaySsid, anchor, size);
      final blocking = labels
          .where((label) => label.area.overlaps(area.inflate(3)))
          .firstOrNull;
      if (blocking == null) {
        labels.add(_NameLabel(ap.displaySsid, anchor, area));
      } else {
        blocking.hiddenCount++;
      }
    }

    for (final label in labels) {
      final text = label.hiddenCount == 0
          ? label.name
          : '${label.name} +${label.hiddenCount}';
      final area = _place(text, label.anchor, size);
      canvas.drawRRect(
        RRect.fromRectAndRadius(area.inflate(2), const Radius.circular(4)),
        Paint()..color = backdrop,
      );
      final painter = _layout(text);
      painter.paint(canvas, area.topLeft);
      painter.dispose();
    }
  }

  /// Titik tengah sisi atas bidang sebuah jaringan.
  Offset _anchorOf(WifiAp ap, Size size) {
    const left = SpectrumChart._leftTitleWidth;
    final plotHeight = size.height - SpectrumChart._bottomTitleHeight;
    final span = ap.occupiedSpans.first;
    final center =
        (axis.position(span.startMhz) + axis.position(span.endMhz)) / 2;
    final depth =
        (SpectrumChart._ceilingDbm - ap.rssi) /
        (SpectrumChart._ceilingDbm - SpectrumChart._floorDbm);
    return Offset(
      left + center / axis.length * (size.width - left),
      depth.clamp(0.0, 1.0) * plotHeight,
    );
  }

  Rect _place(String text, Offset anchor, Size size) {
    const left = SpectrumChart._leftTitleWidth;
    final painter = _layout(text);
    final textSize = painter.size;
    painter.dispose();
    final maxX = math.max(left, size.width - textSize.width);
    return Offset(
          (anchor.dx - textSize.width / 2).clamp(left, maxX),
          math.max(0, anchor.dy - textSize.height - 4),
        ) &
        textSize;
  }

  TextPainter _layout(String text) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: _maxNameWidth);

  @override
  bool shouldRepaint(_NamePainter oldDelegate) =>
      oldDelegate.accessPoints != accessPoints ||
      oldDelegate.axis != axis ||
      oldDelegate.style != style ||
      oldDelegate.backdrop != backdrop;
}

class _NameLabel {
  _NameLabel(this.name, this.anchor, this.area);

  final String name;
  final Offset anchor;
  final Rect area;
  int hiddenCount = 0;
}
