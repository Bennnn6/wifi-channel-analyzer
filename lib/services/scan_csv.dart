import '../models/wifi_ap.dart';

/// Menyusun hasil scan sebagai CSV yang bisa dibuka di Excel atau Sheets.
String buildScanCsv(Iterable<WifiAp> accessPoints, DateTime scannedAt) {
  final rows = [
    [
      'waktu',
      'ssid',
      'bssid',
      'rssi_dbm',
      'pita',
      'channel',
      'frekuensi_mhz',
      'lebar_mhz',
      'keamanan',
      'standar',
    ],
    for (final ap in accessPoints)
      [
        scannedAt.toIso8601String().split('.').first,
        _safeText(ap.displaySsid),
        ap.bssid,
        '${ap.rssi}',
        ap.band.label,
        '${ap.channel ?? ''}',
        '${ap.frequencyMhz}',
        '${ap.channelWidthMhz ?? ''}',
        ap.securityLabel,
        ap.standard ?? '',
      ],
  ];
  // BOM membuat Excel membaca SSID non-ASCII dengan benar.
  return '\uFEFF${rows.map((row) => row.map(_escape).join(',')).join('\r\n')}'
      '\r\n';
}

String scanCsvName(DateTime scannedAt) {
  String two(int value) => value.toString().padLeft(2, '0');
  final date =
      '${scannedAt.year}${two(scannedAt.month)}${two(scannedAt.day)}';
  return 'wifi-scan-$date-${two(scannedAt.hour)}${two(scannedAt.minute)}.csv';
}

/// SSID ditentukan orang lain. Tanda petik mencegah SSID seperti `=CMD()`
/// dijalankan sebagai rumus saat file dibuka di spreadsheet.
String _safeText(String text) =>
    RegExp(r'^[=+\-@\t\r]').hasMatch(text) ? "'$text" : text;

String _escape(String cell) => RegExp('[",\r\n]').hasMatch(cell)
    ? '"${cell.replaceAll('"', '""')}"'
    : cell;
