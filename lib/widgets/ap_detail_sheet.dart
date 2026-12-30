import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/signal_history.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import 'signal_indicator.dart';
import 'signal_trend_chart.dart';

/// Detail lengkap satu AP, riwayat sinyal, dan penanda router sendiri.
class ApDetailSheet extends StatelessWidget {
  const ApDetailSheet({required this.ap, required this.service, super.key});

  final WifiAp ap;
  final WifiScannerService service;

  @override
  Widget build(BuildContext context) {
    final rows = {
      'BSSID': ap.bssid,
      'Sinyal': '${ap.rssi} dBm',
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
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SignalScale(rssi: ap.rssi),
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
                        style: TextStyle(color: context.colors.textMuted),
                      ),
                    ),
                    Expanded(child: Text(value)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            const Text('Sinyal dari scan ke scan'),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: service,
              builder: (context, _) => SignalTrendChart(
                samples: service.historyOf(ap),
                capacity: SignalHistory.maxSamples,
              ),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: service,
              builder: (context, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ini router saya'),
                subtitle: const Text(
                  'Tidak dihitung sebagai gangguan saat memilih channel.',
                ),
                value: service.isOwn(ap),
                onChanged: (own) => unawaited(service.setOwn(ap, own: own)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
