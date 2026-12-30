import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../theme/app_theme.dart';

/// Empat batang sinyal. Jumlah batang ikut membawa arti, bukan warna saja.
class SignalBars extends StatelessWidget {
  const SignalBars({required this.level, super.key});

  final SignalLevel level;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Sinyal ${level.label}',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var bar = 1; bar <= 4; bar++)
          Container(
            width: 5,
            height: 5 + bar * 4.5,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: bar <= level.bars ? context.colors.signal(level)
                  : context.colors.grid,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    ),
  );
}

/// Skala dari lemah ke sangat kuat dengan penanda posisi sinyal saat ini.
class SignalScale extends StatelessWidget {
  const SignalScale({required this.rssi, super.key});

  /// Batas zona dalam dBm, sejalan dengan [SignalLevel.fromRssi].
  static const _bounds = [-95, -75, -67, -55, -35];
  static const _markerWidth = 10.0;

  final int rssi;

  /// Posisi penanda dari 0 (kiri) sampai 1 (kanan). Tiap zona sama lebar.
  static double positionOf(int rssi) {
    final zones = _bounds.length - 1;
    var zone = 0;
    while (zone < zones - 1 && rssi >= _bounds[zone + 1]) {
      zone++;
    }
    final low = _bounds[zone];
    final fraction = (rssi - low) / (_bounds[zone + 1] - low);
    return (zone + fraction.clamp(0.0, 1.0)) / zones;
  }

  @override
  Widget build(BuildContext context) {
    final current = SignalLevel.fromRssi(rssi);
    final levels = SignalLevel.values.reversed.toList();
    final labelStyle = Theme.of(context).textTheme.bodySmall;

    return ExcludeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: 22,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      for (final level in levels)
                        Expanded(
                          child: Container(
                            height: 10,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              color: level == current
                                  ? context.colors.signal(level)
                                  : context.colors.grid,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    left:
                        positionOf(rssi) *
                        (constraints.maxWidth - _markerWidth),
                    child: Container(
                      width: _markerWidth,
                      height: 22,
                      decoration: BoxDecoration(
                        color: context.colors.text,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: context.colors.panel,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final level in levels)
                Expanded(
                  child: Text(
                    level.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: labelStyle?.copyWith(
                      color: level == current
                          ? context.colors.text
                          : context.colors.textMuted,
                      fontWeight: level == current
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
