import 'package:flutter/services.dart';

import '../models/wifi_connection.dart';

/// Jembatan ke MainActivity.kt untuk hal yang tidak disediakan plugin.
class DeviceSettings {
  const DeviceSettings();

  static const _channel = MethodChannel('wifi_channel_analyzer/device');

  Future<bool> isWifiEnabled() => _callBool('isWifiEnabled');

  Future<bool> openLocationSettings() => _callBool('openLocationSettings');

  Future<bool> openWifiSettings() => _callBool('openWifiSettings');

  /// Koneksi saat ini, atau `null` bila HP tidak tersambung ke WiFi.
  ///
  /// Berbeda dengan scan, pembacaan ini tidak kena batas 4 kali per 2 menit.
  Future<WifiConnection?> connection() async {
    final map = await _channel.invokeMapMethod<String, Object?>('connection');
    return map == null ? null : WifiConnection.fromMap(map);
  }

  /// Alamat router di jaringan WiFi saat ini, atau `null` bila tidak ada.
  Future<String?> gateway() => _channel.invokeMethod<String>('gateway');

  /// Alamat HP ini di jaringan WiFi, atau `null` bila tidak tersambung.
  Future<String?> localAddress() =>
      _channel.invokeMethod<String>('localAddress');

  /// Membuka halaman setelan router di browser.
  Future<bool> openRouterPage() => _callBool('openRouterPage');

  /// Membuka dialog simpan file. Bernilai `false` bila pengguna membatalkan.
  Future<bool> saveCsv(String name, String content) =>
      _callBool('saveCsv', {'name': name, 'content': content});

  Future<bool> _callBool(String method, [Map<String, String>? args]) async =>
      await _channel.invokeMethod<bool>(method, args) ?? false;
}
