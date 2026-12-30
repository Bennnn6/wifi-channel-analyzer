import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/ping_result.dart';
import 'device_settings.dart';

/// Bagian jaringan yang paling mungkin bermasalah.
enum NetworkVerdict {
  good('Semua lancar', 'WiFi dan internet kamu tidak bermasalah.'),
  wifiSlow(
    'WiFi-nya yang lambat',
    'Jawaban router lama atau banyak yang hilang. Mendekatlah ke router atau '
        'ganti channel.',
  ),
  internetSlow(
    'Internetnya yang lambat',
    'Sambungan ke router lancar, jadi penyebabnya kemungkinan di penyedia '
        'internet.',
  ),
  internetDown(
    'Internetnya mati',
    'Router menjawab, tetapi internet tidak. Mulai ulang modem, lalu hubungi '
        'penyedia bila masih sama.',
  ),
  disconnected(
    'Tidak ada sambungan',
    'Router dan internet tidak menjawab. Pastikan HP tersambung ke WiFi.',
  );

  const NetworkVerdict(this.title, this.advice);

  final String title;
  final String advice;

  static const _routerLimitMs = 100.0;
  static const _internetLimitMs = 150.0;

  static NetworkVerdict evaluate(PingResult router, PingResult internet) {
    if (!internet.isReachable) {
      return router.isReachable ? internetDown : disconnected;
    }
    // Sebagian router sengaja tidak menjawab ping. Selama internet jalan, itu
    // bukan masalah.
    if (router.isSluggish(_routerLimitMs)) return wifiSlow;
    if (internet.isSluggish(_internetLimitMs)) return internetSlow;
    return good;
  }
}

/// Mengukur jeda ke router dan ke internet untuk mencari letak masalahnya.
class NetworkCheck extends ChangeNotifier {
  NetworkCheck({this._settings = const DeviceSettings()});

  /// Server DNS publik Google, dipakai sebagai wakil "internet".
  static const _internetHost = '8.8.8.8';

  final DeviceSettings _settings;
  bool _isRunning = false;
  bool _disposed = false;
  PingResult? _router;
  PingResult? _internet;

  bool get isRunning => _isRunning;
  PingResult? get router => _router;
  PingResult? get internet => _internet;

  /// `null` sebelum pengecekan pertama selesai.
  NetworkVerdict? get verdict {
    final router = _router;
    final internet = _internet;
    return router == null || internet == null
        ? null
        : NetworkVerdict.evaluate(router, internet);
  }

  Future<void> run() async {
    if (_isRunning) return;
    _isRunning = true;
    notifyListeners();
    try {
      final gateway = await _settings.gateway();
      final (router, internet) = await (
        gateway == null
            ? Future.value(PingResult.unreachable)
            : _ping(gateway),
        _ping(_internetHost),
      ).wait;
      _router = router;
      _internet = internet;
    } on Exception catch (error) {
      debugPrint('Cek koneksi gagal: $error');
      _router = PingResult.unreachable;
      _internet = PingResult.unreachable;
    } finally {
      _isRunning = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<PingResult> _ping(String host) async {
    try {
      final result = await Process.run('/system/bin/ping', [
        '-c', '8', // jumlah ping
        '-i', '0.3', // jeda antar-ping dalam detik
        '-W', '2', // batas tunggu jawaban dalam detik
        host,
      ]);
      return PingResult.parse('${result.stdout}');
    } on ProcessException catch (error) {
      debugPrint('Ping $host tidak bisa dijalankan: $error');
      return PingResult.unreachable;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
