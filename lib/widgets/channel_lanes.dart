import 'package:material_ui/material_ui.dart';

import '../services/channel_analyzer.dart';
import '../theme/app_theme.dart';

/// Channel digambarkan sebagai wadah: makin penuh isinya, makin ramai.
class ChannelLanes extends StatelessWidget {
  const ChannelLanes({
    required this.stats,
    required this.recommendedChannel,
    super.key,
  });

  final List<ChannelStat> stats;
  final int recommendedChannel;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, stat) in stats.indexed) ...[
        if (index > 0) const SizedBox(width: 10),
        Expanded(
          child: _Lane(
            stat: stat,
            isRecommended: stat.channel == recommendedChannel,
          ),
        ),
      ],
    ],
  );
}

class _Lane extends StatelessWidget {
  const _Lane({required this.stat, required this.isRecommended});

  final ChannelStat stat;
  final bool isRecommended;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        children: [
          Container(
            height: 92,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.colors.panelRaised,
              borderRadius: BorderRadius.circular(14),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: isRecommended
                  ? Border.all(color: context.colors.highlight, width: 2)
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    widthFactor: 1,
                    heightFactor: stat.fill,
                    child: ColoredBox(
                      // Transparan supaya nomornya tetap terbaca saat penuh.
                      color: context.colors.load(stat.load).withValues(alpha: 0.5),
                    ),
                  ),
                ),
                Text(
                  '${stat.channel}',
                  semanticsLabel: 'Channel ${stat.channel}',
                  style: textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isRecommended ? 'Pilih ini' : stat.load.label,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: isRecommended
                  ? context.colors.highlightText
                  : context.colors.text,
            ),
          ),
          Text(
            '${stat.overlapCount} jaringan',
            style: textTheme.bodySmall?.copyWith(color: context.colors.textMuted),
          ),
        ],
      ),
    );
  }
}
