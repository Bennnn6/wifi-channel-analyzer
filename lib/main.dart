import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/channel_chart_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/info_screen.dart';
import 'services/connection_monitor.dart';
import 'services/device_settings.dart';
import 'services/scan_csv.dart';
import 'services/wifi_scanner_service.dart';
import 'theme/app_theme.dart';

void main() => runApp(const WifiAnalyzerApp());

class WifiAnalyzerApp extends StatelessWidget {
  const WifiAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'WiFi Analyzer',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const _titles = ['WiFi Analyzer', 'Grafik channel', 'Info'];

  final _service = WifiScannerService();
  final _monitor = ConnectionMonitor();
  int _tab = 0;

  /// Tombol scan mengecil saat daftar digulir agar tidak menutupi kartu.
  bool _isScanButtonExtended = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _monitor.start();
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
    _service.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    final delta = notification.scrollDelta ?? 0;
    if (notification.metrics.axis != Axis.vertical || delta == 0) return false;
    final extended = delta < 0 || notification.metrics.extentBefore == 0;
    if (extended != _isScanButtonExtended) {
      setState(() => _isScanButtonExtended = extended);
    }
    return false;
  }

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
      title: Text(_titles[_tab]),
      backgroundColor: AppColors.background,
      scrolledUnderElevation: 0,
      actions: [
        if (_tab == 0)
          ListenableBuilder(
            listenable: _service,
            builder: (context, _) => IconButton(
              tooltip: 'Simpan hasil scan sebagai CSV',
              icon: const Icon(Icons.save_alt),
              onPressed: _service.accessPoints.isEmpty
                  ? null
                  : () => unawaited(_saveCsv()),
            ),
          ),
      ],
    ),
    body: NotificationListener<ScrollUpdateNotification>(
      onNotification: _onScroll,
      child: IndexedStack(
        index: _tab,
        children: [
          DashboardScreen(service: _service, monitor: _monitor),
          ChannelChartScreen(service: _service),
          const InfoScreen(),
        ],
      ),
    ),
    floatingActionButton: _tab == 2
        ? null
        : _ScanButton(service: _service, isExtended: _isScanButtonExtended),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() {
        _tab = index;
        _isScanButtonExtended = true;
      }),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.wifi), label: 'Dashboard'),
        NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Grafik'),
        NavigationDestination(icon: Icon(Icons.info_outline), label: 'Info'),
      ],
    ),
  );
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.service, required this.isExtended});

  final WifiScannerService service;
  final bool isExtended;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final label = service.isScanning ? 'Memindai...' : 'Scan sekarang';
      return FloatingActionButton.extended(
        tooltip: label,
        isExtended: isExtended,
        onPressed: service.isScanning
            ? null
            : () => unawaited(service.scan(askPermission: true)),
        icon: const Icon(Icons.radar),
        label: Text(label),
      );
    },
  );
}
