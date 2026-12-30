import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_channel_analyzer/models/wifi_ap.dart';
import 'package:wifi_channel_analyzer/models/wifi_connection.dart';
import 'package:wifi_channel_analyzer/services/ap_query.dart';
import 'package:wifi_channel_analyzer/services/channel_advice.dart';
import 'package:wifi_channel_analyzer/services/channel_analyzer.dart';
import 'package:wifi_channel_analyzer/services/scan_csv.dart';
import 'package:wifi_channel_analyzer/services/signal_history.dart';

WifiAp _ap(
  String ssid,
  String bssid, {
  int rssi = -60,
  int frequencyMhz = 2412,
}) => WifiAp(
  ssid: ssid,
  bssid: bssid,
  rssi: rssi,
  frequencyMhz: frequencyMhz,
  channelWidthMhz: 20,
);

void main() {
  test('router yang sama dikenali dari SSID dan lima oktet pertama', () {
    const connection = WifiConnection(
      bssid: 'c0:51:5c:37:f9:7c',
      ssid: 'BEUNA',
      rssi: -69,
      frequencyMhz: 2447,
    );
    expect(connection.isSameRouter(_ap('X', 'C0:51:5C:37:F9:7C')), isTrue);
    expect(connection.isSameRouter(_ap('BEUNA', 'c0:51:5c:37:f9:7e')), isTrue);
    // SSID sama dari perangkat lain, misalnya WiFi kampus.
    expect(connection.isSameRouter(_ap('BEUNA', 'c0:51:5c:00:00:7e')), isFalse);
    expect(connection.isSameRouter(_ap('Lain', 'c0:51:5c:37:f9:7e')), isFalse);
  });

  group('saran channel', () {
    ChannelVerdict? verdict(int channel, List<WifiAp> others) =>
        ChannelAdvice.evaluate(
          channel,
          const ChannelAnalyzer().analyze(WifiBand.ghz24, others),
        )?.verdict;

    test('channel di luar 1, 6, 11 selalu disarankan pindah', () {
      expect(verdict(8, const []), ChannelVerdict.misaligned);
    });

    test('channel ramai disarankan pindah', () {
      expect(verdict(1, [_ap('A', 'a', rssi: -40)]), ChannelVerdict.crowded);
    });

    test('selisih kecil tidak memicu saran pindah', () {
      expect(verdict(1, [_ap('A', 'a', rssi: -90)]), ChannelVerdict.keep);
    });
  });

  test('riwayat sinyal merata-ratakan empat scan terakhir', () {
    final history = SignalHistory();
    for (final rssi in [-90, -60, -62, -58, -60]) {
      history.record([_ap('A', 'a', rssi: rssi)]);
    }
    final ap = _ap('A', 'a', rssi: -60);
    expect(history.samplesOf(ap), [-90, -60, -62, -58, -60]);
    expect(history.averageOf(ap), -60);

    history.record(const []);
    expect(history.samplesOf(ap), isEmpty);
  });

  test('filter dan urutan daftar AP', () {
    final aps = [
      _ap('Zebra', 'z', rssi: -50, frequencyMhz: 5180),
      _ap('alfa', 'a', rssi: -80, frequencyMhz: 2462),
      _ap('', 'h', rssi: -70),
    ];
    List<String> bssids({
      WifiBand? band,
      String search = '',
      ApSort sort = ApSort.signal,
    }) => [
      for (final ap in queryAccessPoints(
        aps,
        band: band,
        search: search,
        sort: sort,
      ))
        ap.bssid,
    ];

    expect(bssids(), ['z', 'h', 'a']);
    expect(bssids(sort: ApSort.channel), ['h', 'a', 'z']);
    expect(bssids(sort: ApSort.name), ['h', 'a', 'z']);
    expect(bssids(band: WifiBand.ghz5), ['z']);
    expect(bssids(search: ' ALFA '), ['a']);
    expect(bssids(search: 'hidden'), ['h']);
  });

  test('CSV aman untuk SSID dengan koma, petik, dan rumus', () {
    final time = DateTime(2026, 12, 30, 9, 5);
    final lines = buildScanCsv([
      _ap('Kost, "Lt 2"', 'a'),
      _ap('=1+1', 'b'),
    ], time).split('\r\n');

    expect(lines.first, startsWith('\uFEFFwaktu,ssid,bssid'));
    expect(lines[1], startsWith('2026-12-30T09:05:00,"Kost, ""Lt 2""",a,-60'));
    expect(lines[2], contains(",'=1+1,b,"));
    expect(scanCsvName(time), 'wifi-scan-20261230-0905.csv');
  });
}
