import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/channel_analyzer.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/channel_bar_chart.dart';
import '../widgets/channel_ranking.dart';
import '../widgets/panel.dart';
import '../widgets/pill_selector.dart';
import '../widgets/scan_status.dart';
import '../widgets/spectrum_axis.dart';
import '../widgets/spectrum_chart.dart';

/// Tab Grafik: spektrum, jumlah jaringan per channel, dan peringkat channel.
class ChannelChartScreen extends StatefulWidget {
  const ChannelChartScreen({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<ChannelChartScreen> createState() => _ChannelChartScreenState();
}

class _ChannelChartScreenState extends State<ChannelChartScreen> {
  WifiBand _band = WifiBand.ghz24;
  String? _selectedBssid;
  int? _selectedChannel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final service = widget.service;
      final analysis = service.analysisFor(_band);
      final aps = [
        for (final ap in service.accessPoints)
          if (ap.band == _band) ap,
      ];
      final channels = ChannelAnalyzer.chartChannels(analysis, aps);
      final axis = SpectrumAxis(_band, channels);
      final is24 = _band == WifiBand.ghz24;

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          ScanStatus(service: service),
          PillSelector<WifiBand>(
            options: [
              for (final band in [WifiBand.ghz24, WifiBand.ghz5])
                (band, band.label),
            ],
            selected: _band,
            onSelected: (band) => setState(() {
              _band = band;
              _selectedBssid = null;
              _selectedChannel = null;
            }),
          ),
          const SizedBox(height: 12),
          Panel(
            title: 'Siapa memakai channel mana',
            subtitle:
                'Makin tinggi, makin kuat. Yang bertumpuk saling mengganggu.',
            child: _ChartArea(
              isEmpty: aps.isEmpty,
              minWidth: is24 ? 0 : 36 + axis.length * 7.0,
              chart: SpectrumChart(
                axis: axis,
                accessPoints: aps,
                ownBssids: {
                  for (final ap in aps)
                    if (service.isOwn(ap)) ap.bssid,
                },
                selectedBssid: _selectedBssid,
                onSelected: (ap) => setState(() => _selectedBssid = ap?.bssid),
              ),
              footer: _describeNetwork(aps),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            title: 'Seberapa ramai tiap channel',
            subtitle: 'Jumlah jaringan lain, tidak termasuk WiFi kamu.',
            child: _ChartArea(
              isEmpty: aps.isEmpty,
              minWidth: is24 ? 0 : 28 + channels.length * 28.0,
              chart: ChannelBarChart(
                analysis: analysis,
                channels: channels,
                selectedChannel: _selectedChannel,
                onSelected: (channel) =>
                    setState(() => _selectedChannel = channel),
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      _LegendItem(context.colors.highlight, 'Disarankan'),
                      _LegendItem(
                        context.colors.trace,
                        is24 ? 'Pilihan lain (1, 6, 11)' : 'Pilihan lain',
                      ),
                      _LegendItem(context.colors.traceMuted, 'Hindari'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _describeChannel(analysis, channels),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            title: 'Urutan channel terbaik',
            subtitle: 'Bar pendek berarti gangguannya sedikit.',
            child: ChannelRanking(
              stats: analysis.ranking,
              recommendedChannel: analysis.recommended.channel,
            ),
          ),
        ],
      );
    },
  );

  Widget _hint(String text) =>
      Text(text, style: TextStyle(color: context.colors.textMuted));

  Widget _describeNetwork(List<WifiAp> aps) {
    final ap = aps.where((ap) => ap.bssid == _selectedBssid).firstOrNull;
    if (ap == null) {
      return _hint('Ketuk satu bidang untuk detailnya.');
    }
    final neighbors = [
      for (final other in aps)
        if (other.bssid != ap.bssid && other.channel == ap.channel)
          other.displaySsid,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${ap.displaySsid}: channel ${ap.channel ?? '?'}, ${ap.widthLabel}, '
          '${ap.rssi} dBm (${ap.signalLevel.label.toLowerCase()})',
        ),
        if (neighbors.isNotEmpty)
          _hint('Juga di channel ini: ${neighbors.join(', ')}'),
      ],
    );
  }

  Widget _describeChannel(BandAnalysis analysis, List<int> channels) {
    final channel = _selectedChannel;
    if (channel == null || !channels.contains(channel)) {
      return _hint('Ketuk satu batang untuk detailnya.');
    }
    final stat = analysis.statFor(channel);
    final strongest = stat.strongestRssi;
    return Text(
      'Channel $channel ${stat.load.label.toLowerCase()}: '
      '${stat.apCount} jaringan di sini, '
      '${stat.overlapCount - stat.apCount} bertumpuk dari channel lain'
      '${strongest == null ? '' : ', terkuat $strongest dBm'}.',
    );
  }
}

/// Area grafik dengan keterangan di bawahnya. Bila grafik lebih lebar dari
/// layar, muncul scrollbar yang selalu terlihat.
class _ChartArea extends StatelessWidget {
  const _ChartArea({
    required this.isEmpty,
    required this.minWidth,
    required this.chart,
    required this.footer,
  });

  final bool isEmpty;
  final double minWidth;
  final Widget chart;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    if (isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Text(
          'Belum ada jaringan di pita ini.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 240,
          child: _WideChart(minWidth: minWidth, child: chart),
        ),
        const SizedBox(height: 12),
        footer,
      ],
    );
  }
}

/// Memberi scrollbar yang selalu terlihat bila grafik lebih lebar dari layar.
class _WideChart extends StatefulWidget {
  const _WideChart({required this.minWidth, required this.child});

  final double minWidth;
  final Widget child;

  @override
  State<_WideChart> createState() => _WideChartState();
}

class _WideChartState extends State<_WideChart> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (widget.minWidth <= constraints.maxWidth) return widget.child;
      return Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          // Ruang agar label teratas dan scrollbar tidak terpotong.
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: SizedBox(width: widget.minWidth, child: widget.child),
        ),
      );
    },
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
