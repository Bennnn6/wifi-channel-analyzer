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
    // Skala bar minimal 3 (ambang "Padat") agar channel sepi tetap pendek.
    final maxScore = stats.fold(
      3.0,
      (max, stat) => stat.score > max ? stat.score : max,
    );

    return Column(
      children: [
        for (final stat in stats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 60,
                  child: Text(
                    'Ch ${stat.channel}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontFeatures: tabularFigures,
                      fontWeight: stat.channel == recommendedChannel
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: stat.channel == recommendedChannel
                          ? AppColors.highlightText
                          : AppColors.text,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: stat.score / maxScore,
                      minHeight: 8,
                      color: stat.load.color,
                      backgroundColor: AppColors.grid,
                    ),
                  ),
                ),
                SizedBox(
                  width: 54,
                  child: Text(
                    '${stat.overlapCount} AP',
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
                SizedBox(
                  width: 62,
                  child: Text(
                    stat.load.label,
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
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
