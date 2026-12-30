import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_channel_analyzer/models/wifi_ap.dart';
import 'package:wifi_channel_analyzer/services/channel_analyzer.dart';
import 'package:wifi_channel_analyzer/services/scan_throttle.dart';
import 'package:wifi_channel_analyzer/widgets/spectrum_axis.dart';

WifiAp _ap(int frequencyMhz, int rssi, {int widthMhz = 20}) => WifiAp(
  ssid: 'AP',
  bssid: '$frequencyMhz/$rssi',
  rssi: rssi,
  frequencyMhz: frequencyMhz,
  channelWidthMhz: widthMhz,
);

void main() {
  const analyzer = ChannelAnalyzer();

  group('2.4 GHz', () {
    test('memilih channel kosong di antara 1, 6, dan 11', () {
      final result = analyzer.analyze(WifiBand.ghz24, [
        _ap(2412, -50),
        _ap(2412, -60),
        _ap(2462, -70),
      ]);
      expect(result.recommended.channel, 6);
      expect(result.busiest?.channel, 1);
      expect(result.busiest?.apCount, 2);
    });

    test('dua AP lemah lebih baik daripada satu AP sangat kuat', () {
      final result = analyzer.analyze(WifiBand.ghz24, [
        _ap(2412, -50),
        _ap(2412, -60),
        _ap(2437, -45),
        _ap(2462, -85),
        _ap(2462, -88),
      ]);
      expect(result.recommended.channel, 11);
    });

    test('channel dengan skor hampir sama ditandai setara', () {
      final result = analyzer.analyze(WifiBand.ghz24, [
        _ap(2412, -79),
        _ap(2437, -50),
        _ap(2462, -81),
      ]);
      expect(result.recommended.channel, 11);
      expect(result.equivalents.map((stat) => stat.channel), [1]);
    });

    test('AP di channel 3 membebani channel 1 dan 6, tetapi tidak 11', () {
      final result = analyzer.analyze(WifiBand.ghz24, [_ap(2422, -50)]);
      expect(result.statFor(1).overlapCount, 1);
      expect(result.statFor(1).apCount, 0);
      expect(result.statFor(6).overlapCount, 1);
      expect(result.statFor(11).overlapCount, 0);
      expect(result.recommended.channel, 11);
    });
  });

  group('5 GHz', () {
    test('AP 80 MHz membebani seluruh bloknya', () {
      final result = analyzer.analyze(WifiBand.ghz5, [
        _ap(5180, -50, widthMhz: 80),
      ]);
      for (final channel in [36, 40, 44, 48]) {
        expect(result.statFor(channel).overlapCount, 1);
      }
      expect(result.statFor(52).overlapCount, 0);
      expect(result.recommended.channel, 149);
    });

    test('skor seri diputuskan oleh blok 80 MHz yang lebih lengang', () {
      final result = analyzer.analyze(WifiBand.ghz5, [_ap(5180, -50)]);
      expect(result.recommended.channel, 149);
    });
  });

  group('grafik 5 GHz', () {
    List<int> channelsFor(List<WifiAp> aps) => ChannelAnalyzer.chartChannels(
      analyzer.analyze(WifiBand.ghz5, aps),
      aps,
    );

    test('channel DFS tanpa AP disembunyikan', () {
      expect(channelsFor([_ap(5745, -83), _ap(5805, -50)]), [
        36,
        40,
        44,
        48,
        149,
        153,
        157,
        161,
        165,
      ]);
    });

    test('kelompok DFS yang dipakai AP tetap tampil', () {
      final channels = channelsFor([_ap(5180, -60, widthMhz: 160)]);
      expect(channels, containsAll([52, 56, 60, 64]));
      expect(channels, isNot(contains(100)));
    });

    test('sumbu melompat dari channel 48 ke 149', () {
      final axis = SpectrumAxis(WifiBand.ghz5, channelsFor([_ap(5745, -83)]));
      expect(axis.breaks, [16]);
      expect(axis.length, 36);
      expect(axis.position(5180), 2);
      expect(axis.position(5745), 18);
      expect(axis.labels[18], 149);
    });
  });

  test('pita kosong tetap punya rekomendasi tanpa channel terpadat', () {
    final result = analyzer.analyze(WifiBand.ghz24, const []);
    expect(result.recommended.channel, 1);
    expect(result.recommended.load, ChannelLoad.empty);
    expect(result.busiest, isNull);
  });

  test('kuota scan: 4 kali per 2 menit', () {
    final start = DateTime(2026);
    final throttle = ScanThrottle();
    for (var i = 0; i < 4; i++) {
      final now = start.add(Duration(seconds: i * 10));
      expect(throttle.blockedUntil(now), isNull);
      throttle.record(now);
    }
    final reopensAt = start.add(const Duration(minutes: 2));
    expect(
      throttle.blockedUntil(start.add(const Duration(seconds: 40))),
      reopensAt,
    );
    expect(throttle.blockedUntil(reopensAt), isNull);
  });
}
