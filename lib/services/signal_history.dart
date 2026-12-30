import '../models/wifi_ap.dart';

/// Riwayat RSSI tiap AP dari beberapa scan terakhir.
///
/// RSSI wajar naik turun beberapa dB antar-scan. Rata-ratanya membuat
/// rekomendasi channel tidak berubah-ubah hanya karena satu scan.
class SignalHistory {
  static const maxSamples = 20;
  static const averageOver = 4;

  final Map<String, List<int>> _samples = {};

  void record(Iterable<WifiAp> accessPoints) {
    final latest = {for (final ap in accessPoints) ap.bssid: ap.rssi};
    // AP yang hilang dari scan memulai riwayat baru saat muncul lagi.
    _samples.removeWhere((bssid, _) => !latest.containsKey(bssid));
    latest.forEach((bssid, rssi) {
      final samples = _samples.putIfAbsent(bssid, () => [])..add(rssi);
      if (samples.length > maxSamples) samples.removeAt(0);
    });
  }

  List<int> samplesOf(WifiAp ap) =>
      List.unmodifiable(_samples[ap.bssid] ?? const <int>[]);

  /// Rata-rata [averageOver] scan terakhir, atau RSSI saat ini bila belum ada.
  int averageOf(WifiAp ap) {
    final samples = _samples[ap.bssid];
    if (samples == null) return ap.rssi;
    final recent = samples.length <= averageOver
        ? samples
        : samples.sublist(samples.length - averageOver);
    return (recent.reduce((a, b) => a + b) / recent.length).round();
  }
}
