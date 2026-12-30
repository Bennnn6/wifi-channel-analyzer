import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'panel.dart';
import 'signal_indicator.dart';

/// Kartu satu access point. Ketuk untuk melihat detail lengkap.
class ApCard extends StatelessWidget {
  const ApCard({required this.ap, required this.service, super.key});

  final WifiAp ap;
  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = ap.signalLevel;
    final muted = textTheme.bodySmall?.copyWith(
      color: AppColors.textMuted,
      fontFeatures: tabularFigures,
    );

    return Panel(
      onTap: () => unawaited(
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: AppColors.panel,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _ApDetailSheet(ap: ap, service: service),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SignalBars(level: level),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ap.displaySsid,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${ap.rssi} dBm',
                style: textTheme.titleMedium?.copyWith(
                  fontFeatures: tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SignalMeter(ap: ap),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(ap.bssid, style: muted)),
              Text(level.label, style: muted),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Tag(ap.channel == null ? 'Ch ?' : 'Ch ${ap.channel}'),
              _Tag('${ap.frequencyMhz} MHz'),
              _Tag('Lebar ${ap.channelWidthMhz == null ? '?' : ap.widthLabel}'),
              _Tag(ap.securityLabel),
              if (service.isOwn(ap)) const _Tag('Router saya', active: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.active = false});

  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.panelRaised,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: active ? AppColors.highlightText : AppColors.text,
        fontFeatures: tabularFigures,
      ),
    ),
  );
}

class _ApDetailSheet extends StatelessWidget {
  const _ApDetailSheet({required this.ap, required this.service});

  final WifiAp ap;
  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final rows = {
      'BSSID': ap.bssid,
      'Sinyal': '${ap.rssi} dBm (${ap.signalLevel.label})',
      'Pita': ap.band.label,
      'Channel primer': '${ap.channel ?? 'tidak dikenal'}',
      'Frekuensi': '${ap.frequencyMhz} MHz',
      'Lebar channel': ap.widthLabel,
      'Frekuensi tengah': '${ap.occupiedCenterMhz.round()} MHz',
      'Keamanan': ap.securityLabel,
      'Standar': ap.standard ?? 'tidak dilaporkan',
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ap.displaySsid,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            for (final MapEntry(:key, :value) in rows.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 140,
                      child: Text(
                        key,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Expanded(child: Text(value)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: service,
              builder: (context, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ini router saya'),
                subtitle: const Text(
                  'Tidak dihitung sebagai interferensi saat memilih channel.',
                ),
                value: service.isOwn(ap),
                onChanged: (own) => service.setOwn(ap, own: own),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
