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
            height: 4.0 + bar * 4,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: bar <= level.bars ? level.color : AppColors.grid,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
      ],
    ),
  );
}

/// Bar horizontal yang panjangnya mengikuti RSSI.
class SignalMeter extends StatelessWidget {
  const SignalMeter({required this.ap, super.key});

  final WifiAp ap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: LinearProgressIndicator(
      value: ap.signalFraction,
      minHeight: 6,
      color: ap.signalLevel.color,
      backgroundColor: AppColors.grid,
      semanticsLabel: 'Kekuatan sinyal ${ap.rssi} dBm',
    ),
  );
}
