import '../models/wifi_ap.dart';

enum ApSort {
  signal('Sinyal'),
  channel('Channel'),
  name('Nama');

  const ApSort(this.label);

  final String label;
}

/// Menyaring dan mengurutkan daftar AP untuk Dashboard.
///
/// [band] `null` berarti semua pita.
List<WifiAp> queryAccessPoints(
  Iterable<WifiAp> accessPoints, {
  WifiBand? band,
  String search = '',
  ApSort sort = ApSort.signal,
}) {
  final keyword = search.trim().toLowerCase();
  int bySignal(WifiAp a, WifiAp b) => b.rssi.compareTo(a.rssi);

  return [
    for (final ap in accessPoints)
      if ((band == null || ap.band == band) &&
          ap.displaySsid.toLowerCase().contains(keyword))
        ap,
  ]..sort((a, b) {
    final primary = switch (sort) {
      ApSort.signal => 0,
      ApSort.channel => a.frequencyMhz.compareTo(b.frequencyMhz),
      ApSort.name => a.displaySsid.toLowerCase().compareTo(
        b.displaySsid.toLowerCase(),
      ),
    };
    return primary != 0 ? primary : bySignal(a, b);
  });
}
