import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'channel_ranking.dart';
import 'panel.dart';

/// Kartu rekomendasi channel dan tiga angka ringkasan.
class DashboardSummary extends StatelessWidget {
  const DashboardSummary({required this.service, super.key});

  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final aps = service.accessPoints;
    final count24 = aps.where((ap) => ap.band == WifiBand.ghz24).length;
    final count5 = aps.where((ap) => ap.band == WifiBand.ghz5).length;
    final strongest = aps.firstOrNull;
    final busiest = service.analysisFor(WifiBand.ghz24).busiest;

    return Column(
      children: [
        _RecommendationPanel(service: service),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total AP',
                  value: '${aps.length}',
                  detail: '2.4G: $count24, 5G: $count5',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: 'Terkuat',
                  value: strongest == null ? '-' : '${strongest.rssi}',
                  detail: strongest == null
                      ? 'dBm'
                      : 'dBm, ${strongest.displaySsid}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  label: '2.4G terpadat',
                  value: busiest == null ? '-' : 'Ch ${busiest.channel}',
                  detail: busiest == null
                      ? 'belum ada AP'
                      : '${busiest.apCount} AP',
                ),
              ),
            ],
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
    final textTheme = Theme.of(context).textTheme;
    final analysis24 = service.analysisFor(WifiBand.ghz24);
    final best24 = analysis24.recommended;
    final best5 = service.analysisFor(WifiBand.ghz5).recommended;

    if (service.accessPoints.isEmpty) {
      return Panel(
        child: SizedBox(
          width: double.infinity,
          child: Text(
            'Rekomendasi channel muncul setelah scan pertama selesai.',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _BestChannel(
                  label: 'Terbaik di 2.4 GHz',
                  channel: best24.channel,
                ),
              ),
              Expanded(
                child: _BestChannel(
                  label: 'Terbaik di 5 GHz',
                  channel: best5.channel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ChannelRanking(
            // Urutan 1, 6, 11 dibuat tetap agar mudah dibandingkan antar-scan.
            stats: [
              for (final stat in analysis24.channels)
                if (analysis24.ranking.contains(stat)) stat,
            ],
            recommendedChannel: best24.channel,
          ),
        ],
      ),
    );
  }
}

class _BestChannel extends StatelessWidget {
  const _BestChannel({required this.label, required this.channel});

  final String label;
  final int channel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
        ),
        Text(
          'Ch $channel',
          style: textTheme.headlineMedium?.copyWith(
            color: AppColors.highlightText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.textMuted);
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(value, style: textTheme.titleLarge, maxLines: 1),
          Text(
            detail,
            style: muted,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
