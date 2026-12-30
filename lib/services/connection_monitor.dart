import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/wifi_connection.dart';
import 'device_settings.dart';

/// Memantau RSSI koneksi saat ini secara langsung, terpisah dari scan.
class ConnectionMonitor extends ChangeNotifier {
  ConnectionMonitor({this._settings = const DeviceSettings()});

  static const interval = Duration(seconds: 2);

  /// Dua menit data pada [interval] 2 detik.
  static const maxSamples = 60;

  final DeviceSettings _settings;
  final List<int> _samples = [];
  WifiConnection? _connection;
  Timer? _timer;
  bool _isReading = false;
  bool _hasRead = false;
  bool _disposed = false;

  /// `null` bila HP tidak tersambung ke WiFi.
  WifiConnection? get connection => _connection;

  /// Bernilai `true` setelah koneksi pernah berhasil dibaca.
  bool get hasRead => _hasRead;

  /// RSSI dari yang terlama ke terbaru untuk AP yang sedang dipakai.
  List<int> get samples => List.unmodifiable(_samples);

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(interval, (_) => unawaited(_read()));
    unawaited(_read());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _read() async {
    if (_isReading) return;
    _isReading = true;
    try {
      final latest = await _settings.connection();
      if (_disposed) return;
      if (latest?.bssid != _connection?.bssid) _samples.clear();
      _connection = latest;
      _hasRead = true;
      if (latest != null) {
        _samples.add(latest.rssi);
        if (_samples.length > maxSamples) _samples.removeAt(0);
      }
      notifyListeners();
    } on Exception catch (error) {
      debugPrint('Gagal membaca koneksi WiFi: $error');
    } finally {
      _isReading = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
