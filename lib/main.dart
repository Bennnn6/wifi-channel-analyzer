import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/channel_chart_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/info_screen.dart';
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
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_service.scan(askPermission: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _service.onResumed();
    if (state == AppLifecycleState.paused) _service.onPaused();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_titles[_tab]),
      backgroundColor: AppColors.background,
      scrolledUnderElevation: 0,
    ),
    body: IndexedStack(
      index: _tab,
      children: [
        DashboardScreen(service: _service),
        ChannelChartScreen(service: _service),
        const InfoScreen(),
      ],
    ),
    floatingActionButton: _tab == 2 ? null : _ScanButton(service: _service),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.wifi), label: 'Dashboard'),
        NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Grafik'),
        NavigationDestination(icon: Icon(Icons.info_outline), label: 'Info'),
      ],
    ),
  );
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.service});

  final WifiScannerService service;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) => FloatingActionButton.extended(
      onPressed: service.isScanning
          ? null
          : () => unawaited(service.scan(askPermission: true)),
      icon: const Icon(Icons.radar),
      label: Text(service.isScanning ? 'Memindai...' : 'Scan sekarang'),
    ),
  );
}
