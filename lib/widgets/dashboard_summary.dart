import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'channel_lanes.dart';
import 'panel.dart';

/// Rekomendasi channel dan empat kotak ringkasan.
class DashboardSummary extends StatelessWidget {
  const DashboardSummary({
    required this.service,
    required this.onOpenNetworks,
    required this.onOpenCharts,
    super.key,
  });

  final WifiScannerService service;
  final VoidCallback onOpenNetworks;
  final VoidCallback onOpenCharts;

  @override
  Widget build(BuildContext context) {
    final aps = service.accessPoints;
    if (aps.isEmpty) {
      return const Panel(
        title: 'Channel paling lega',
        child: Text('Muncul setelah scan pertama selesai.'),
      );
    }

    final count24 = aps.where((ap) => ap.band == WifiBand.ghz24).length;
    final count5 = aps.where((ap) => ap.band == WifiBand.ghz5).length;
    final busiest = service.analysisFor(WifiBand.ghz24).busiest;
    final best5 = service.analysisFor(WifiBand.ghz5).recommended;

    return Column(
      children: [
        _RecommendationPanel(service: service),
        const SizedBox(height: 12),
        _TileRow(
          _SummaryTile(
            icon: Icons.wifi_find,
            value: '${aps.length} jaringan',
            detail: '2.4G: $count24, 5G: $count5',
            onTap: onOpenNetworks,
          ),
          _SummaryTile(
            icon: Icons.thumb_up_alt_outlined,
            isHighlighted: true,
            value: 'Channel ${best5.channel}',
            detail: 'Terbaik di 5 GHz',
            onTap: onOpenCharts,
          ),
        ),
        const SizedBox(height: 12),
        _TileRow(
          _SummaryTile(
            icon: Icons.signal_cellular_alt,
            value: '${aps.first.rssi} dBm',
            detail: 'Terkuat, ${aps.first.displaySsid}',
            onTap: onOpenNetworks,
          ),
          _SummaryTile(
            icon: Icons.groups_outlined,
            value: busiest == null ? 'Kosong' : 'Channel ${busiest.channel}',
            detail: 'Teramai di 2.4 GHz',
            onTap: onOpenCharts,
          ),
        ),
      ],
    );
  }
}

class _RecommendationPanel extends StatelessWidget {
  const _RecommendationPanel({required this.service});

  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final analysis24 = service.analysisFor(WifiBand.ghz24);
    final best24 = analysis24.recommended.channel;
    final equivalents = [
      for (final stat in analysis24.equivalents) stat.channel,
    ];

    return Panel(
      title: 'Channel paling lega',
      subtitle: 'Untuk router 2.4 GHz. Makin rendah isinya, makin sepi.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChannelLanes(
            // Urutan 1, 6, 11 dibuat tetap agar mudah dibandingkan antar-scan.
            stats: [
              for (final stat in analysis24.channels)
                if (analysis24.ranking.contains(stat)) stat,
            ],
            recommendedChannel: best24,
          ),
          if (equivalents.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Channel ${equivalents.join(' dan ')} hampir sama baiknya dengan '
              '$best24.',
            ),
          ],
        ],
      ),
    );
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow(this.left, this.right);

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    ),
  );
}

/// Kotak ringkasan yang membuka tab terkait saat diketuk.
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.value,
    required this.detail,
    required this.onTap,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String value;
  final String detail;
  final VoidCallback onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Panel(
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isHighlighted
                    ? context.colors.highlightSoft
                    : context.colors.traceSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: isHighlighted
                    ? context.colors.highlightText
                    : context.colors.trace,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
