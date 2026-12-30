import 'package:material_ui/material_ui.dart';

import '../services/channel_analyzer.dart';
import '../theme/app_theme.dart';

/// Baris perbandingan channel: nomor, bar skor, jumlah AP, dan status.
class ChannelRanking extends StatelessWidget {
  const ChannelRanking({
    required this.stats,
    required this.recommendedChannel,
    super.key,
  });

  final List<ChannelStat> stats;
  final int recommendedChannel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final stat in stats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Text(
                    'Ch ${stat.channel}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontFeatures: tabularFigures,
                      fontWeight: stat.channel == recommendedChannel
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: stat.channel == recommendedChannel
                          ? context.colors.highlightText
                          : context.colors.text,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: stat.fill,
                      minHeight: 8,
                      color: context.colors.load(stat.load),
                      backgroundColor: context.colors.grid,
                    ),
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: Text(
                    '${stat.overlapCount} jaringan',
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
                SizedBox(
                  width: 58,
                  child: Text(
                    stat.load.label,
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
