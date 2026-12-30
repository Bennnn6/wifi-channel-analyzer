import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wifi_scan/wifi_scan.dart';

import '../models/wifi_ap.dart';
import '../models/wifi_connection.dart';
import 'channel_advice.dart';
import 'channel_analyzer.dart';
import 'device_settings.dart';
import 'own_router_store.dart';
import 'scan_throttle.dart';
import 'signal_history.dart';

/// Penghalang scan yang perlu ditindaklanjuti pengguna.
enum ScannerIssue {
  permissionRequired,
  permissionBlocked,
  approximateLocation,
  locationOff,
  wifiOff,
  unsupported,
  failed,
}

/// Mengurus permission, scan, auto-refresh, dan analisis channel.
class WifiScannerService extends ChangeNotifier {
  WifiScannerService({
    this._settings = const DeviceSettings(),
    this._ownRouterStore = const OwnRouterStore(),
  });

  static const autoInterval = Duration(seconds: 30);
  static const _resultTimeout = Duration(seconds: 12);
  static const _analyzer = ChannelAnalyzer();

  final DeviceSettings _settings;
  final OwnRouterStore _ownRouterStore;
  final ScanThrottle _throttle = ScanThrottle();
  final SignalHistory _history = SignalHistory();

  /// Pilihan manual pengguna, mengalahkan deteksi otomatis.
  Map<String, bool>? _ownChoices;
  WifiConnection? _connection;

  StreamSubscription<List<WiFiAccessPoint>>? _subscription;
  Completer<void>? _pendingScan;
  Timer? _autoTimer;
  bool _inBackground = false;
  bool _disposed = false;

  List<WifiAp> _accessPoints = const [];
  BandAnalysis _analysis24 = _analyzer.analyze(WifiBand.ghz24, const []);
  BandAnalysis _analysis5 = _analyzer.analyze(WifiBand.ghz5, const []);
  ScannerIssue? _issue;
  bool _isScanning = false;
  bool _autoRefresh = true;
  bool _scanRejected = false;
  DateTime? _throttledUntil;
  DateTime? _lastUpdated;
  DateTime? _nextScanAt;

  /// AP hasil scan terakhir, urut dari sinyal terkuat.
  List<WifiAp> get accessPoints => _accessPoints;

  ScannerIssue? get issue => _issue;
  bool get isScanning => _isScanning;
  bool get autoRefresh => _autoRefresh;

  /// Waktu hasil baru terakhir. `null` berarti baru ada data simpanan sistem.
  DateTime? get lastUpdated => _lastUpdated;

  /// Jadwal auto-refresh berikutnya.
  DateTime? get nextScanAt => _nextScanAt;

  /// Terisi saat permintaan scan terakhir melewati kuota Android.
  DateTime? get throttledUntil => _throttledUntil;

  /// Android menolak scan meskipun hitungan kuota aplikasi masih tersisa.
  bool get scanRejected => _scanRejected;

  BandAnalysis analysisFor(WifiBand band) =>
      band == WifiBand.ghz24 ? _analysis24 : _analysis5;

  /// RSSI [ap] dari scan ke scan, dari yang terlama ke terbaru.
  List<int> historyOf(WifiAp ap) => _history.samplesOf(ap);

  /// Router yang sedang dipakai HP otomatis dianggap router sendiri, kecuali
  /// pengguna memilih lain.
  bool isOwn(WifiAp ap) =>
      _ownChoices?[ap.bssid] ?? _connection?.isSameRouter(ap) ?? false;

  /// Menandai AP sebagai router sendiri agar tidak dihitung interferensi.
  Future<void> setOwn(WifiAp ap, {required bool own}) async {
    final choices = _ownChoices ??= {};
    choices[ap.bssid] = own;
    _recalculate();
    _notify();
    await _ownRouterStore.save(choices);
  }

  /// Saran channel untuk router yang sedang dipakai.
  ChannelAdvice? adviceFor(WifiConnection connection) {
    final ap = _accessPoints.where(connection.isConnectedTo).firstOrNull;
    final channel = ap?.channel;
    if (ap == null || channel == null || !isOwn(ap)) return null;
    return switch (ap.band) {
      WifiBand.ghz24 || WifiBand.ghz5 => ChannelAdvice.evaluate(
        channel,
        analysisFor(ap.band),
      ),
      _ => null,
    };
  }

  void setAutoRefresh(bool enabled) {
    _autoRefresh = enabled;
    if (!_isScanning) _scheduleNextScan();
    _notify();
  }

  /// Menjalankan satu siklus scan.
  ///
  /// Dialog permission hanya muncul bila [askPermission] bernilai `true`,
  /// sehingga auto-refresh tidak pernah memunculkan dialog sendiri.
  Future<void> scan({bool askPermission = false}) async {
    if (_isScanning || _disposed) return;
    _autoTimer?.cancel();
    _nextScanAt = null;
    _throttledUntil = null;
    _scanRejected = false;
    _isScanning = true;
    _notify();

    try {
      _issue = await _checkReadiness(askPermission: askPermission);
      if (_issue == null) {
        _ownChoices ??= await _ownRouterStore.load();
        _connection = await _settings.connection();
        await _listenForResults();
        await _startScan();
      }
    } on Exception catch (error) {
      debugPrint('Scan WiFi gagal: $error');
      _issue = ScannerIssue.failed;
    } finally {
      _pendingScan = null;
      _isScanning = false;
      _scheduleNextScan();
      _notify();
    }
  }

  /// Membuka jalan keluar yang sesuai dengan [issue] saat ini.
  Future<void> resolveIssue() async {
    switch (_issue) {
      case ScannerIssue.permissionBlocked || ScannerIssue.approximateLocation:
        await openAppSettings();
      case ScannerIssue.locationOff:
        await _settings.openLocationSettings();
      case ScannerIssue.wifiOff:
        await _settings.openWifiSettings();
      case ScannerIssue.permissionRequired || ScannerIssue.failed:
        await scan(askPermission: true);
      case ScannerIssue.unsupported || null:
        break;
    }
  }

  /// Dipanggil saat aplikasi kembali ke layar, misalnya dari Setelan.
  void onResumed() {
    _inBackground = false;
    if (_isScanning) return;
    final updated = _lastUpdated;
    final isStale =
        updated == null || DateTime.now().difference(updated) > autoInterval;
    if (_issue != null || (_autoRefresh && isStale)) {
      unawaited(scan());
    } else {
      _scheduleNextScan();
      _notify();
    }
  }

  /// Menghentikan auto-refresh di background agar hemat baterai dan kuota.
  void onPaused() {
    _inBackground = true;
    _autoTimer?.cancel();
    _nextScanAt = null;
  }

  Future<ScannerIssue?> _checkReadiness({required bool askPermission}) async {
    var permission = await Permission.locationWhenInUse.status;
    if (!permission.isGranted && askPermission) {
      permission = await Permission.locationWhenInUse.request();
    }
    if (permission.isPermanentlyDenied || permission.isRestricted) {
      return ScannerIssue.permissionBlocked;
    }
    if (!permission.isGranted) return ScannerIssue.permissionRequired;

    return switch (await WiFiScan.instance.canStartScan(
      askPermissions: false,
    )) {
      CanStartScan.yes => null,
      CanStartScan.noLocationServiceDisabled => ScannerIssue.locationOff,
      CanStartScan.noLocationPermissionRequired =>
        ScannerIssue.permissionRequired,
      CanStartScan.noLocationPermissionDenied => ScannerIssue.permissionBlocked,
      CanStartScan.noLocationPermissionUpgradeAccuracy =>
        ScannerIssue.approximateLocation,
      CanStartScan.notSupported => ScannerIssue.unsupported,
      _ => ScannerIssue.failed,
    };
  }

  Future<void> _startScan() async {
    final blockedUntil = _throttle.blockedUntil(DateTime.now());
    if (blockedUntil != null) {
      _throttledUntil = blockedUntil;
      await _loadCachedResults();
      return;
    }

    final pending = _pendingScan = Completer<void>();
    if (await WiFiScan.instance.startScan()) {
      _throttle.record(DateTime.now());
      await pending.future.timeout(
        _resultTimeout,
        onTimeout: _loadCachedResults,
      );
      return;
    }

    _pendingScan = null;
    if (!await _settings.isWifiEnabled()) {
      _issue = ScannerIssue.wifiOff;
      return;
    }
    _scanRejected = true;
    await _loadCachedResults();
  }

  /// Android juga mengirim hasil scan milik sistem dan aplikasi lain, jadi
  /// daftar tetap bisa segar walaupun kuota aplikasi ini sedang habis.
  Future<void> _listenForResults() async {
    if (_subscription != null) return;
    _subscription = WiFiScan.instance.onScannedResultsAvailable.listen(
      (results) => _applyResults(
        results,
        // Sebelum scan pertama, event bisa berisi data simpanan sistem.
        isFresh: _pendingScan != null || _lastUpdated != null,
      ),
      onError: (Object error) => debugPrint('Stream hasil scan: $error'),
    );
    // Tampilkan data simpanan dulu selagi menunggu scan pertama selesai.
    await _loadCachedResults();
  }

  Future<void> _loadCachedResults() async => _applyResults(
    await WiFiScan.instance.getScannedResults(),
    isFresh: false,
  );

  void _applyResults(List<WiFiAccessPoint> results, {required bool isFresh}) {
    if (_disposed) return;
    final byBssid = {for (final raw in results) raw.bssid: WifiAp.fromScan(raw)};
    _accessPoints = List.unmodifiable(
      byBssid.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi)),
    );
    if (isFresh) {
      _lastUpdated = DateTime.now();
      _history.record(_accessPoints);
    }
    _recalculate();

    final pending = _pendingScan;
    if (pending != null && !pending.isCompleted) pending.complete();
    _notify();
  }

  void _recalculate() {
    final others = [
      for (final ap in _accessPoints)
        if (!isOwn(ap)) ap.withRssi(_history.averageOf(ap)),
    ];
    _analysis24 = _analyzer.analyze(WifiBand.ghz24, others);
    _analysis5 = _analyzer.analyze(WifiBand.ghz5, others);
  }

  void _scheduleNextScan() {
    _autoTimer?.cancel();
    _nextScanAt = null;
    if (!_autoRefresh || _inBackground || _disposed) return;

    final now = DateTime.now();
    var next = now.add(autoInterval);
    final blockedUntil = _throttle.blockedUntil(now);
    if (blockedUntil != null && blockedUntil.isAfter(next)) next = blockedUntil;

    _nextScanAt = next;
    _autoTimer = Timer(next.difference(now), () => unawaited(scan()));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _autoTimer?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
