import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'ap_detail_sheet.dart';
import 'panel.dart';
import 'signal_indicator.dart';

/// Satu jaringan di daftar. Ketuk untuk melihat detail lengkap.
class ApCard extends StatelessWidget {
  const ApCard({required this.ap, required this.service, super.key});

  final WifiAp ap;
  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: context.colors.textMuted,
      fontFeatures: tabularFigures,
    );

    return Panel(
      onTap: () => unawaited(
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: context.colors.panel,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => ApDetailSheet(ap: ap, service: service),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SignalBars(level: ap.signalLevel),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        ap.displaySsid,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (service.isOwn(ap)) ...[
                      const SizedBox(width: 8),
                      const OwnBadge(),
                    ],
                  ],
                ),
                Text(
                  [
                    'Ch ${ap.channel ?? '?'}',
                    ap.band.label,
                    ap.securityLabel,
                  ].join(', '),
                  style: muted,
                ),
                Text(ap.bssid, style: muted),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${ap.rssi} dBm',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: tabularFigures,
                ),
              ),
              Text(ap.signalLevel.label, style: muted),
            ],
          ),
        ],
      ),
    );
  }
}

/// Penanda jaringan milik pengguna.
class OwnBadge extends StatelessWidget {
  const OwnBadge({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'WiFi kamu',
    style: Theme.of(context).textTheme.labelMedium?.copyWith(
      color: context.colors.ownText,
      fontWeight: FontWeight.w600,
    ),
  );
}
