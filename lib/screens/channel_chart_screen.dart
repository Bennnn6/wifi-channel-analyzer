import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/channel_analyzer.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/channel_bar_chart.dart';
import '../widgets/channel_ranking.dart';
import '../widgets/panel.dart';
import '../widgets/scan_status.dart';
import '../widgets/spectrum_axis.dart';
import '../widgets/spectrum_chart.dart';

/// Tab 2: spektrum, jumlah AP per channel, dan peringkat channel.
class ChannelChartScreen extends StatefulWidget {
  const ChannelChartScreen({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<ChannelChartScreen> createState() => _ChannelChartScreenState();
}

class _ChannelChartScreenState extends State<ChannelChartScreen> {
  WifiBand _band = WifiBand.ghz24;
  String? _selectedBssid;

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
      final selected = aps
          .where((ap) => ap.bssid == _selectedBssid)
          .firstOrNull;
      final is24 = _band == WifiBand.ghz24;
      final channels = ChannelAnalyzer.chartChannels(analysis, aps);
      final axis = SpectrumAxis(_band, channels);

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          ScanStatus(service: service),
          const SizedBox(height: 12),
          SegmentedButton<WifiBand>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: WifiBand.ghz24, label: Text('2.4 GHz')),
              ButtonSegment(value: WifiBand.ghz5, label: Text('5 GHz')),
            ],
            selected: {_band},
            onSelectionChanged: (selection) => setState(() {
              _band = selection.first;
              _selectedBssid = null;
            }),
          ),
          const SizedBox(height: 12),
          _ChartPanel(
            title: 'Spektrum sinyal',
            subtitle:
                'Makin terang areanya, makin banyak AP yang bertumpuk. '
                'Sumbu tegak dalam dBm.',
            isEmpty: aps.isEmpty,
            minChartWidth: is24 ? 0 : 36 + axis.length * 7.0,
            chart: SpectrumChart(
              axis: axis,
              accessPoints: aps,
              selectedBssid: _selectedBssid,
              onSelected: (ap) => setState(() => _selectedBssid = ap?.bssid),
            ),
            footer: _SelectedAp(ap: selected),
          ),
          const SizedBox(height: 8),
          _ChartPanel(
            title: 'Jumlah AP per channel',
            subtitle: is24
                ? 'Channel 1, 6, dan 11 tidak saling overlap. Tahan batang '
                      'untuk detail.'
                : 'Channel DFS (52 sampai 144) hanya tampil bila ada AP-nya. '
                      'Tahan batang untuk detail.',
            isEmpty: aps.isEmpty,
            minChartWidth: is24 ? 0 : 28 + channels.length * 28.0,
            chart: ChannelBarChart(analysis: analysis, channels: channels),
            footer: Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                const _LegendItem(AppColors.highlight, 'Rekomendasi'),
                _LegendItem(AppColors.trace, is24 ? '1, 6, 11' : 'Non-DFS'),
                const _LegendItem(AppColors.traceMuted, 'Lainnya'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peringkat channel ${_band.label}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Bar pendek berarti interferensi rendah. Jumlah AP termasuk '
                  'yang overlap dari channel sebelah.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
                ChannelRanking(
                  stats: analysis.ranking,
                  recommendedChannel: analysis.recommended.channel,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _ChartPanel extends StatelessWidget {
  const _ChartPanel({
    required this.title,
    required this.subtitle,
    required this.isEmpty,
    required this.minChartWidth,
    required this.chart,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final bool isEmpty;

  /// Grafik bisa digeser ke samping bila lebih lebar dari layar.
  final double minChartWidth;
  final Widget chart;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada AP terdeteksi di pita ini.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : _WideChart(minWidth: minChartWidth, child: chart),
        ),
        const SizedBox(height: 12),
        footer,
      ],
    ),
  );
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

class _SelectedAp extends StatelessWidget {
  const _SelectedAp({required this.ap});

  final WifiAp? ap;

  @override
  Widget build(BuildContext context) {
    final ap = this.ap;
    if (ap == null) {
      return const Text(
        'Ketuk salah satu bidang untuk melihat nama AP.',
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            ap.displaySsid,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.highlightText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text('Ch ${ap.channel ?? '?'}, ${ap.widthLabel}, ${ap.rssi} dBm'),
      ],
    );
  }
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
