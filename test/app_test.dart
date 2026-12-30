import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wifi_channel_analyzer/main.dart';
import 'package:wifi_channel_analyzer/models/wifi_ap.dart';
import 'package:wifi_channel_analyzer/models/wifi_connection.dart';
import 'package:wifi_channel_analyzer/services/channel_advice.dart';
import 'package:wifi_channel_analyzer/services/channel_analyzer.dart';
import 'package:wifi_channel_analyzer/theme/app_theme.dart';
import 'package:wifi_channel_analyzer/widgets/channel_bar_chart.dart';
import 'package:wifi_channel_analyzer/widgets/channel_lanes.dart';
import 'package:wifi_channel_analyzer/widgets/connection_card.dart';
import 'package:wifi_channel_analyzer/widgets/signal_indicator.dart';
import 'package:wifi_channel_analyzer/widgets/spectrum_axis.dart';
import 'package:wifi_channel_analyzer/widgets/spectrum_chart.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildAppTheme(Brightness.light),
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, height: 300, child: child)),
  ),
);

void main() {
  testWidgets('keempat tab dan panduan bisa dibuka', (tester) async {
    // Layar tinggi supaya semua kartu di tab Alat terlihat tanpa digulir.
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const WifiAnalyzerApp());
    await tester.pump();
    expect(find.text('Scan sekarang'), findsOneWidget);

    await tester.tap(find.text('Jaringan'));
    await tester.pump();
    expect(find.text('Cari nama WiFi'), findsOneWidget);

    await tester.tap(find.text('Grafik'));
    await tester.pump();
    expect(find.text('Siapa memakai channel mana'), findsOneWidget);

    await tester.tap(find.text('Alat'));
    await tester.pump();
    expect(find.text('Internet lambat?'), findsOneWidget);
    expect(find.text('Siapa yang memakai WiFi ini?'), findsOneWidget);
    expect(find.text('Sinyal tiap ruangan'), findsOneWidget);
    expect(find.text('Scan sekarang'), findsNothing);

    await tester.tap(find.byTooltip('Panduan dan istilah'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Memperbaiki WiFi rumah'), findsOneWidget);
  });

  testWidgets('warna mengikuti mode gelap HP', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const WifiAnalyzerApp());
    await tester.pump();
    final context = tester.element(find.text('Scan sekarang'));
    expect(context.colors, same(AppColors.dark));
  });

  test('penanda skala sinyal sejalan dengan kategorinya', () {
    expect(SignalScale.positionOf(-120), 0);
    expect(SignalScale.positionOf(-75), 0.25);
    expect(SignalScale.positionOf(-67), 0.5);
    expect(SignalScale.positionOf(-55), 0.75);
    expect(SignalScale.positionOf(-20), 1);
  });

  testWidgets('channel yang disarankan diberi tanda', (tester) async {
    final analysis = const ChannelAnalyzer().analyze(WifiBand.ghz24, const [
      WifiAp(ssid: 'A', bssid: 'a', rssi: -50, frequencyMhz: 2412),
      WifiAp(ssid: 'B', bssid: 'b', rssi: -60, frequencyMhz: 2437),
    ]);
    await tester.pumpWidget(
      _host(
        ChannelLanes(
          stats: analysis.ranking,
          recommendedChannel: analysis.recommended.channel,
        ),
      ),
    );
    expect(find.text('11'), findsOneWidget);
    expect(find.text('Pilih ini'), findsOneWidget);
    expect(find.text('1 jaringan'), findsNWidgets(2));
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
          ownBssids: const {'b'},
          selectedBssid: 'a',
          onSelected: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('36'), findsOneWidget);
    expect(find.text('161'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        ChannelBarChart(
          analysis: analysis,
          channels: channels,
          selectedChannel: 161,
          onSelected: (_) {},
        ),
      ),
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
    expect(find.text('Tersambung ke BEUNA'), findsOneWidget);
    expect(find.text('Sinyal sedang'), findsOneWidget);
    expect(find.textContaining('kecepatan 144 Mbps'), findsOneWidget);
    expect(find.textContaining('ke channel 1'), findsOneWidget);
    expect(find.textContaining('Terendah -72 dBm'), findsOneWidget);
  });
}
