import 'package:flutter/services.dart';

/// Jembatan kecil ke MainActivity.kt untuk status WiFi dan halaman Setelan.
class DeviceSettings {
  const DeviceSettings();

  static const _channel = MethodChannel('wifi_channel_analyzer/device');

  Future<bool> isWifiEnabled() => _call('isWifiEnabled');

  Future<bool> openLocationSettings() => _call('openLocationSettings');

  Future<bool> openWifiSettings() => _call('openWifiSettings');

  Future<bool> _call(String method) async =>
      await _channel.invokeMethod<bool>(method) ?? false;
}
