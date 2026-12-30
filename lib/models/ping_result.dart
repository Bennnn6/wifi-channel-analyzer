/// Hasil beberapa kali ping ke satu alamat.
class PingResult {
  const PingResult({required this.lossPercent, this.averageMs});

  /// Tidak ada balasan sama sekali.
  static const unreachable = PingResult(lossPercent: 100);

  /// Membaca ringkasan keluaran perintah `ping` Android.
  factory PingResult.parse(String output) {
    final loss = RegExp(r'([\d.]+)% packet loss').firstMatch(output);
    if (loss == null) return unreachable;
    // Contoh: rtt min/avg/max/mdev = 12.1/15.3/20.4/2.8 ms
    final average = RegExp(r'= [\d.]+/([\d.]+)/').firstMatch(output);
    return PingResult(
      lossPercent: double.parse(loss.group(1)!),
      averageMs: average == null ? null : double.parse(average.group(1)!),
    );
  }

  final double lossPercent;
  final double? averageMs;

  bool get isReachable => averageMs != null && lossPercent < 100;

  /// Banyak balasan hilang, atau balasannya lebih lama dari [limitMs].
  bool isSluggish(double limitMs) {
    final average = averageMs;
    return average != null && (lossPercent >= 20 || average > limitMs);
  }

  String get label {
    final average = averageMs;
    if (average == null) return 'Tidak ada jawaban';
    final delay = '${average.round()} ms';
    return lossPercent == 0
        ? delay
        : '$delay, ${lossPercent.round()}% hilang';
  }
}
