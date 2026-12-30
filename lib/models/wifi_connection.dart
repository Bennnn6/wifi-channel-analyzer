import 'wifi_ap.dart';

/// Koneksi WiFi yang sedang dipakai HP.
class WifiConnection {
  const WifiConnection({
    required this.bssid,
    required this.rssi,
    required this.frequencyMhz,
    this.ssid,
    this.linkSpeedMbps,
  });

  factory WifiConnection.fromMap(Map<String, Object?> map) {
    final speed = map['linkSpeedMbps'] as int?;
    return WifiConnection(
      bssid: map['bssid']! as String,
      rssi: map['rssi']! as int,
      frequencyMhz: map['frequencyMhz']! as int,
      ssid: map['ssid'] as String?,
      linkSpeedMbps: speed != null && speed > 0 ? speed : null,
    );
  }

  final String bssid;
  final int rssi;
  final int frequencyMhz;
  final String? ssid;
  final int? linkSpeedMbps;

  int? get channel => channelFromFrequency(frequencyMhz);

  SignalLevel get signalLevel => SignalLevel.fromRssi(rssi);

  bool isConnectedTo(WifiAp ap) =>
      ap.bssid.toLowerCase() == bssid.toLowerCase();

  /// Apakah [ap] dipancarkan router yang sama, misalnya pita 5 GHz-nya.
  ///
  /// Router memberi BSSID berurutan untuk tiap pita, jadi lima oktet pertama
  /// sama. Nama yang sama saja tidak cukup: WiFi kampus memakai satu SSID
  /// untuk banyak AP, dan AP lain itu tetap interferensi.
  bool isSameRouter(WifiAp ap) {
    if (isConnectedTo(ap)) return true;
    return ap.ssid == ssid && _devicePart(ap.bssid) == _devicePart(bssid);
  }

  static String _devicePart(String bssid) {
    final lastSeparator = bssid.lastIndexOf(':');
    return bssid
        .substring(0, lastSeparator < 0 ? bssid.length : lastSeparator)
        .toLowerCase();
  }
}
