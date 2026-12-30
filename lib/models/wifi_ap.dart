import 'dart:math' as math;

import 'package:wifi_scan/wifi_scan.dart';

/// Pita frekuensi WiFi.
enum WifiBand {
  ghz24('2.4 GHz'),
  ghz5('5 GHz'),
  ghz6('6 GHz'),
  other('Lainnya');

  const WifiBand(this.label);

  final String label;

  static WifiBand fromFrequency(int mhz) {
    if (mhz >= 2400 && mhz < 2500) return WifiBand.ghz24;
    if (mhz >= 5150 && mhz < 5925) return WifiBand.ghz5;
    if (mhz >= 5925 && mhz <= 7125) return WifiBand.ghz6;
    return WifiBand.other;
  }
}

/// Mengubah frekuensi tengah channel primer (MHz) menjadi nomor channel.
///
/// Mengembalikan `null` bila frekuensi tidak jatuh tepat di grid channel.
int? channelFromFrequency(int mhz) {
  // Channel 14 (Jepang) tidak mengikuti grid 5 MHz.
  if (mhz == 2484) return 14;
  if (mhz >= 2412 && mhz <= 2472) return _onGrid(mhz - 2407);
  if (mhz >= 5160 && mhz <= 5885) return _onGrid(mhz - 5000);
  // Channel 2 di 6 GHz juga di luar grid utama (basis 5950 MHz).
  if (mhz == 5935) return 2;
  if (mhz >= 5955 && mhz <= 7115) return _onGrid(mhz - 5950);
  return null;
}

int? _onGrid(int offsetMhz) => offsetMhz % 5 == 0 ? offsetMhz ~/ 5 : null;

/// Kebalikan dari [channelFromFrequency] untuk pita 2.4 GHz dan 5 GHz.
int frequencyFromChannel(int channel, WifiBand band) => switch (band) {
  WifiBand.ghz24 => channel == 14 ? 2484 : 2407 + channel * 5,
  WifiBand.ghz5 => 5000 + channel * 5,
  _ => throw ArgumentError.value(band, 'band', 'Hanya 2.4 GHz dan 5 GHz'),
};

/// Kategori kekuatan sinyal berdasarkan RSSI.
enum SignalLevel {
  veryStrong('Sangat kuat', 4, '-55 dBm atau lebih'),
  strong('Kuat', 3, '-67 s.d. -56 dBm'),
  fair('Sedang', 2, '-75 s.d. -68 dBm'),
  weak('Lemah', 1, 'di bawah -75 dBm');

  const SignalLevel(this.label, this.bars, this.range);

  final String label;
  final int bars;
  final String range;

  static SignalLevel fromRssi(int rssi) {
    if (rssi >= -55) return SignalLevel.veryStrong;
    if (rssi >= -67) return SignalLevel.strong;
    if (rssi >= -75) return SignalLevel.fair;
    return SignalLevel.weak;
  }
}

/// Rentang spektrum yang ditempati sebuah sinyal.
class FrequencySpan {
  const FrequencySpan(this.startMhz, this.endMhz);

  FrequencySpan.centered(double centerMhz, num widthMhz)
    : startMhz = centerMhz - widthMhz / 2,
      endMhz = centerMhz + widthMhz / 2;

  final double startMhz;
  final double endMhz;

  double overlapMhz(FrequencySpan other) => math.max(
    0,
    math.min(endMhz, other.endMhz) - math.max(startMhz, other.startMhz),
  );
}

/// Satu access point hasil scan.
class WifiAp {
  const WifiAp({
    required this.ssid,
    required this.bssid,
    required this.rssi,
    required this.frequencyMhz,
    this.channelWidthMhz,
    this.centerFrequencyMhz,
    this.secondSegmentCenterMhz,
    this.capabilities = '',
    this.standard,
  });

  factory WifiAp.fromScan(WiFiAccessPoint raw) {
    final isSplit = raw.channelWidth == WiFiChannelWidth.mhz80Plus80;
    return WifiAp(
      ssid: raw.ssid,
      bssid: raw.bssid,
      rssi: raw.level,
      frequencyMhz: raw.frequency,
      channelWidthMhz: switch (raw.channelWidth) {
        WiFiChannelWidth.mhz20 => 20,
        WiFiChannelWidth.mhz40 => 40,
        WiFiChannelWidth.mhz80 || WiFiChannelWidth.mhz80Plus80 => 80,
        WiFiChannelWidth.mhz160 => 160,
        WiFiChannelWidth.mhz320 => 320,
        _ => null,
      },
      centerFrequencyMhz: _positive(raw.centerFrequency0),
      secondSegmentCenterMhz: isSplit ? _positive(raw.centerFrequency1) : null,
      capabilities: raw.capabilities,
      standard: switch (raw.standard) {
        WiFiStandards.legacy => '802.11a/b/g',
        WiFiStandards.n => 'Wi-Fi 4 (n)',
        WiFiStandards.ac => 'Wi-Fi 5 (ac)',
        WiFiStandards.ax => 'Wi-Fi 6 (ax)',
        WiFiStandards.be => 'Wi-Fi 7 (be)',
        WiFiStandards.ad => 'WiGig (ad)',
        _ => null,
      },
    );
  }

  WifiAp withRssi(int rssi) => WifiAp(
    ssid: ssid,
    bssid: bssid,
    rssi: rssi,
    frequencyMhz: frequencyMhz,
    channelWidthMhz: channelWidthMhz,
    centerFrequencyMhz: centerFrequencyMhz,
    secondSegmentCenterMhz: secondSegmentCenterMhz,
    capabilities: capabilities,
    standard: standard,
  );

  static const hiddenLabel = '<Hidden>';

  final String ssid;
  final String bssid;

  /// Kekuatan sinyal terima dalam dBm (selalu negatif).
  final int rssi;

  /// Frekuensi tengah channel primer 20 MHz.
  final int frequencyMhz;

  /// Lebar channel, atau `null` bila Android tidak melaporkannya.
  final int? channelWidthMhz;

  /// Frekuensi tengah seluruh channel untuk lebar 40 MHz ke atas.
  final int? centerFrequencyMhz;

  /// Titik tengah segmen kedua, hanya untuk mode 80+80 MHz.
  final int? secondSegmentCenterMhz;

  final String capabilities;
  final String? standard;

  bool get isHidden => ssid.replaceAll('\u0000', '').trim().isEmpty;

  String get displaySsid => isHidden ? hiddenLabel : ssid;

  WifiBand get band => WifiBand.fromFrequency(frequencyMhz);

  int? get channel => channelFromFrequency(frequencyMhz);

  SignalLevel get signalLevel => SignalLevel.fromRssi(rssi);

  /// RSSI dipetakan ke 0..1 untuk indikator bar (-90 dBm = 0, -30 dBm = 1).
  double get signalFraction => ((rssi + 90) / 60).clamp(0.0, 1.0);

  String get widthLabel {
    if (secondSegmentCenterMhz != null) return '80+80 MHz';
    final width = channelWidthMhz;
    return width == null ? 'Lebar tidak diketahui' : '$width MHz';
  }

  String get securityLabel {
    final caps = capabilities.toUpperCase();
    final hasSae = caps.contains('SAE');
    final hasPsk = caps.contains('PSK');
    if (caps.contains('EAP')) return 'Enterprise';
    if (hasSae && hasPsk) return 'WPA2/WPA3';
    if (hasSae) return 'WPA3';
    if (caps.contains('OWE')) return 'Enhanced Open';
    if (caps.contains('WPA2') || caps.contains('RSN')) return 'WPA2';
    if (caps.contains('WPA')) return 'WPA';
    if (caps.contains('WEP')) return 'WEP';
    return 'Terbuka';
  }

  /// Titik tengah spektrum yang benar-benar ditempati AP ini.
  double get occupiedCenterMhz {
    final width = channelWidthMhz ?? 20;
    if (width <= 20) return frequencyMhz.toDouble();

    // Di 5 GHz blok 40/80/160 MHz posisinya tetap, jadi dihitung langsung dari
    // channel primer. Ini tidak bergantung pada kualitas data driver.
    final primary = channel;
    if (band == WifiBand.ghz5 && primary != null) {
      final base = primary <= 64 ? 36 : (primary <= 144 ? 100 : 149);
      final channelsPerBlock = width ~/ 20;
      final block = ((primary - base) ~/ 4) ~/ channelsPerBlock;
      final firstChannel = base + block * channelsPerBlock * 4;
      final centerChannel = firstChannel + (channelsPerBlock - 1) * 2;
      return (5000 + centerChannel * 5).toDouble();
    }

    // Di pita lain pakai laporan driver selama masih mencakup channel primer.
    final reported = centerFrequencyMhz;
    if (reported != null && (frequencyMhz - reported).abs() <= width / 2 - 10) {
      return reported.toDouble();
    }
    return frequencyMhz.toDouble();
  }

  /// Bagian spektrum yang ditempati. Mode 80+80 MHz menghasilkan dua rentang.
  List<FrequencySpan> get occupiedSpans {
    final second = secondSegmentCenterMhz;
    return [
      FrequencySpan.centered(occupiedCenterMhz, channelWidthMhz ?? 20),
      if (second != null) FrequencySpan.centered(second.toDouble(), 80),
    ];
  }

  static int? _positive(int? value) =>
      value != null && value > 0 ? value : null;
}
