import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wifi_channel_analyzer/main.dart';
import 'package:wifi_channel_analyzer/models/wifi_ap.dart';
import 'package:wifi_channel_analyzer/models/wifi_connection.dart';
import 'package:wifi_channel_analyzer/services/channel_advice.dart';
import 'package:wifi_channel_analyzer/services/channel_analyzer.dart';
import 'package:wifi_channel_analyzer/theme/app_theme.dart';
import 'package:wifi_channel_analyzer/widgets/channel_bar_chart.dart';
import 'package:wifi_channel_analyzer/widgets/connection_card.dart';
import 'package:wifi_channel_analyzer/widgets/spectrum_axis.dart';
import 'package:wifi_channel_analyzer/widgets/spectrum_chart.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, height: 300, child: child)),
  ),
);

void main() {
  testWidgets('ketiga tab bisa dibuka tanpa hasil scan', (tester) async {
    // Layar tinggi supaya seluruh isi Dashboard terlihat tanpa digulir.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WifiAnalyzerApp());
    await tester.pump();
    expect(find.text('Cari SSID'), findsOneWidget);

    await tester.tap(find.text('Grafik'));
    await tester.pump();
    expect(find.text('Spektrum sinyal'), findsOneWidget);

    await tester.tap(find.text('Info'));
    await tester.pump();
    expect(find.text('Arti nilai RSSI'), findsOneWidget);
  });

  testWidgets('grafik 5 GHz menampilkan channel 36 dan 161', (tester) async {
    const aps = [
      WifiAp(ssid: 'A', bssid: 'a', rssi: -50, frequencyMhz: 5805),
      WifiAp(ssid: 'B', bssid: 'b', rssi: -83, frequencyMhz: 5745),
    ];
    final analysis = const ChannelAnalyzer().analyze(WifiBand.ghz5, aps);
    final channels = ChannelAnalyzer.chartChannels(analysis, aps);

    await tester.pumpWidget(
      _host(
        SpectrumChart(
          axis: SpectrumAxis(WifiBand.ghz5, channels),
          accessPoints: aps,
          selectedBssid: 'a',
          onSelected: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('36'), findsOneWidget);
    expect(find.text('161'), findsOneWidget);

    await tester.pumpWidget(
      _host(ChannelBarChart(analysis: analysis, channels: channels)),
    );
    await tester.pumpAndSettle();
    expect(find.text('36'), findsOneWidget);
    expect(find.text('161'), findsOneWidget);
  });

  testWidgets('kartu koneksi menampilkan sinyal dan saran', (tester) async {
    await tester.pumpWidget(
      _host(
        const SingleChildScrollView(
          child: ConnectionCard(
            connection: WifiConnection(
              bssid: 'c0:51:5c:37:f9:7c',
              ssid: 'BEUNA',
              rssi: -69,
              frequencyMhz: 2447,
              linkSpeedMbps: 144,
            ),
            samples: [-70, -69, -72],
            advice: ChannelAdvice(ChannelVerdict.misaligned, 8, 1),
          ),
        ),
      ),
    );
    expect(find.text('BEUNA'), findsOneWidget);
    expect(find.text('-69 dBm'), findsOneWidget);
    expect(find.textContaining('ke channel 1'), findsOneWidget);
    expect(find.textContaining('Terendah -72 dBm'), findsOneWidget);
  });
}
