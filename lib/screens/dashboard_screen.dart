import 'package:material_ui/material_ui.dart';

import '../services/connection_monitor.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_card.dart';
import '../widgets/dashboard_summary.dart';
import '../widgets/panel.dart';
import '../widgets/scan_status.dart';

/// Tab Ringkasan: kondisi WiFi saat ini dan channel yang sebaiknya dipakai.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.service,
    required this.monitor,
    required this.onOpenNetworks,
    required this.onOpenCharts,
    super.key,
  });

  final WifiScannerService service;
  final ConnectionMonitor monitor;
  final VoidCallback onOpenNetworks;
  final VoidCallback onOpenCharts;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) => RefreshIndicator(
      onRefresh: () => service.scan(askPermission: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          ScanStatus(service: service),
          // Bagian ini digambar ulang sendiri tiap sinyal langsung berubah.
          ListenableBuilder(
            listenable: monitor,
            builder: (context, _) => _buildConnection(context),
          ),
          DashboardSummary(
            service: service,
            onOpenNetworks: onOpenNetworks,
            onOpenCharts: onOpenCharts,
          ),
        ],
      ),
    ),
  );

  Widget _buildConnection(BuildContext context) {
    final connection = monitor.connection;
    if (connection != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          child: ConnectionCard(
            connection: connection,
            samples: monitor.samples,
            advice: service.adviceFor(connection),
          ),
        ),
      );
    }
    // Tanpa izin lokasi Android juga menyembunyikan koneksi, jadi jangan
    // menyebut "tidak tersambung" selama masih ada masalah lain.
    if (!monitor.hasRead || service.issue != null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConnectionHeadline('Tidak tersambung ke WiFi'),
            SizedBox(height: 4),
            Text(
              'Saran channel di bawah tetap bisa dipakai.',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
