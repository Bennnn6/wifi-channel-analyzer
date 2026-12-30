import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_channel_analyzer/models/wifi_ap.dart';

WifiAp _ap({
  String ssid = 'Test',
  int frequencyMhz = 2437,
  int? widthMhz = 20,
  int? centerMhz,
  String capabilities = '',
}) => WifiAp(
  ssid: ssid,
  bssid: '00:00:00:00:00:01',
  rssi: -50,
  frequencyMhz: frequencyMhz,
  channelWidthMhz: widthMhz,
  centerFrequencyMhz: centerMhz,
  capabilities: capabilities,
);

void main() {
  test('konversi frekuensi ke channel', () {
    const expected = {
      2412: 1,
      2437: 6,
      2462: 11,
      2472: 13,
      2484: 14,
      5180: 36,
      5320: 64,
      5500: 100,
      5720: 144,
      5745: 149,
      5825: 165,
      5955: 1,
      7115: 233,
    };
    expected.forEach((mhz, channel) {
      expect(channelFromFrequency(mhz), channel, reason: '$mhz MHz');
    });
    expect(channelFromFrequency(2413), isNull);
    expect(channelFromFrequency(900), isNull);
  });

  test('pita dibedakan dari frekuensi, bukan nomor channel', () {
    expect(_ap(frequencyMhz: 2412).band, WifiBand.ghz24);
    expect(_ap(frequencyMhz: 5180).band, WifiBand.ghz5);
    expect(_ap(frequencyMhz: 5955).band, WifiBand.ghz6);
  });

  test('SSID kosong atau berisi NUL ditampilkan sebagai <Hidden>', () {
    expect(_ap(ssid: '').displaySsid, '<Hidden>');
    expect(_ap(ssid: '\u0000\u0000').displaySsid, '<Hidden>');
    expect(_ap(ssid: 'Kost Lt 2').displaySsid, 'Kost Lt 2');
  });

  test('titik tengah blok 5 GHz mengikuti lebar channel', () {
    // Channel 44 termasuk blok 80 MHz bertitik tengah channel 42.
    expect(_ap(frequencyMhz: 5220, widthMhz: 80).occupiedCenterMhz, 5210);
    // Channel 40 termasuk blok 40 MHz bertitik tengah channel 38.
    expect(_ap(frequencyMhz: 5200, widthMhz: 40).occupiedCenterMhz, 5190);
    // Channel 157 termasuk blok 80 MHz bertitik tengah channel 155.
    expect(_ap(frequencyMhz: 5785, widthMhz: 80).occupiedCenterMhz, 5775);
  });

  test('titik tengah 40 MHz di 2.4 GHz memakai laporan yang masuk akal', () {
    expect(_ap(widthMhz: 40, centerMhz: 2447).occupiedCenterMhz, 2447);
    expect(_ap(widthMhz: 40, centerMhz: 5000).occupiedCenterMhz, 2437);
  });

  test('label keamanan', () {
    expect(_ap(capabilities: '[ESS]').securityLabel, 'Terbuka');
    expect(_ap(capabilities: '[WPA2-PSK-CCMP][ESS]').securityLabel, 'WPA2');
    expect(_ap(capabilities: '[RSN-SAE-CCMP][ESS]').securityLabel, 'WPA3');
    expect(
      _ap(capabilities: '[RSN-PSK+SAE-CCMP][ESS]').securityLabel,
      'WPA2/WPA3',
    );
  });
}
