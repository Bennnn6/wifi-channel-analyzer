import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/channel_chart_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/info_screen.dart';
import 'screens/network_list_screen.dart';
import 'screens/tools_screen.dart';
import 'services/connection_monitor.dart';
import 'services/device_scanner.dart';
import 'services/device_settings.dart';
import 'services/network_check.dart';
import 'services/room_log.dart';
import 'services/scan_csv.dart';
import 'services/wifi_scanner_service.dart';
import 'theme/app_theme.dart';
import 'widgets/scan_bar.dart';

void main() => runApp(const WifiAnalyzerApp());

class WifiAnalyzerApp extends StatelessWidget {
  const WifiAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WiFi Analyzer',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(Brightness.light),
    darkTheme: buildAppTheme(Brightness.dark),
    home: const HomeShell(),
  );
}

enum _Tab {
  summary('Ringkasan', Icons.speed),
  networks('Jaringan', Icons.wifi),
  charts('Grafik', Icons.bar_chart),
  tools('Alat', Icons.construction);

  const _Tab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  /// Isi dibatasi selebar ini agar tetap enak dibaca di layar lebar.
  static const _maxContentWidth = 640.0;

  final _service = WifiScannerService();
  final _monitor = ConnectionMonitor();
  final _check = NetworkCheck();
  final _scanner = DeviceScanner();
  final _rooms = RoomLog();
  _Tab _tab = _Tab.summary;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _monitor.start();
    unawaited(_rooms.load());
    unawaited(_service.scan(askPermission: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _monitor.start();
      _service.onResumed();
    } else if (state == AppLifecycleState.paused) {
      _monitor.stop();
      _service.onPaused();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _monitor.dispose();
    _check.dispose();
    _scanner.dispose();
    _rooms.dispose();
    _service.dispose();
    super.dispose();
  }

  void _open(_Tab tab) => setState(() => _tab = tab);

  void _openGuide() => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const InfoScreen()),
    ),
  );

  Future<void> _saveCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    final scannedAt = _service.lastUpdated ?? DateTime.now();
    String message;
    try {
      final saved = await const DeviceSettings().saveCsv(
        scanCsvName(scannedAt),
        buildScanCsv(_service.accessPoints, scannedAt),
      );
      if (!saved) return;
      message = 'Hasil scan tersimpan.';
    } on Exception catch (error) {
      debugPrint('Gagal menyimpan CSV: $error');
      message = 'File gagal disimpan. Coba pilih folder lain.';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 20,
      title: Text(
        _tab == _Tab.summary ? 'WiFi Analyzer' : _tab.label,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
      backgroundColor: context.colors.background,
      scrolledUnderElevation: 0,
      actions: [
        if (_tab == _Tab.networks)
          ListenableBuilder(
            listenable: _service,
            builder: (context, _) => TextButton.icon(
              icon: const Icon(Icons.save_alt),
              label: const Text('Simpan CSV'),
              onPressed: _service.accessPoints.isEmpty
                  ? null
                  : () => unawaited(_saveCsv()),
            ),
          ),
        IconButton(
          tooltip: 'Panduan dan istilah',
          icon: const Icon(Icons.help_outline),
          onPressed: _openGuide,
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: IndexedStack(
          index: _tab.index,
          children: [
            DashboardScreen(
              service: _service,
              monitor: _monitor,
              onOpenNetworks: () => _open(_Tab.networks),
              onOpenCharts: () => _open(_Tab.charts),
            ),
            NetworkListScreen(service: _service),
            ChannelChartScreen(service: _service),
            ToolsScreen(
              check: _check,
              scanner: _scanner,
              log: _rooms,
              monitor: _monitor,
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_tab != _Tab.tools) ScanBar(service: _service),
        NavigationBar(
          height: 64,
          selectedIndex: _tab.index,
          onDestinationSelected: (index) => _open(_Tab.values[index]),
          destinations: [
            for (final tab in _Tab.values)
              NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          ],
        ),
      ],
    ),
  );
}
