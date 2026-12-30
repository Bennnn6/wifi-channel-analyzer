/// Mencatat kuota scan Android agar aplikasi tidak menabrak batas sistem.
///
/// Sejak Android 9, aplikasi di foreground hanya boleh memanggil `startScan()`
/// 4 kali per 2 menit. Panggilan berikutnya ditolak sistem.
class ScanThrottle {
  static const maxScans = 4;
  static const window = Duration(minutes: 2);

  final List<DateTime> _starts = [];

  void record(DateTime startedAt) => _starts.add(startedAt);

  /// Waktu kuota terbuka lagi, atau `null` bila scan boleh dilakukan sekarang.
  DateTime? blockedUntil(DateTime now) {
    _starts.removeWhere((start) => !start.add(window).isAfter(now));
    return _starts.length < maxScans ? null : _starts.first.add(window);
  }
}
