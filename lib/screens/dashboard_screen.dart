import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ap_card.dart';
import '../widgets/dashboard_summary.dart';
import '../widgets/scan_status.dart';

/// Tab 1: ringkasan, filter, dan daftar access point.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _searchController = TextEditingController();

  /// `null` berarti semua pita, termasuk 6 GHz.
  WifiBand? _band;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<WifiAp> _filter(List<WifiAp> aps) {
    final query = _searchController.text.trim().toLowerCase();
    return [
      for (final ap in aps)
        if ((_band == null || ap.band == _band) &&
            ap.displaySsid.toLowerCase().contains(query))
          ap,
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final service = widget.service;
      final aps = _filter(service.accessPoints);

      return RefreshIndicator(
        onRefresh: () => service.scan(askPermission: true),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.list(
                children: [
                  ScanStatus(service: service),
                  const SizedBox(height: 12),
                  DashboardSummary(service: service),
                  const SizedBox(height: 16),
                  _buildBandFilter(),
                  const SizedBox(height: 12),
                  _buildSearchField(),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (aps.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(32),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    service.accessPoints.isEmpty
                        ? 'Belum ada access point. Ketuk Scan sekarang.'
                        : 'Tidak ada access point yang cocok dengan filter.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ),
            SliverPadding(
              // Ruang bawah agar kartu terakhir tidak tertutup tombol scan.
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              sliver: SliverList.separated(
                itemCount: aps.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) => ApCard(
                  key: ValueKey(aps[index].bssid),
                  ap: aps[index],
                  service: service,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _buildBandFilter() => SegmentedButton<WifiBand?>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: null, label: Text('Semua')),
      ButtonSegment(value: WifiBand.ghz24, label: Text('2.4 GHz')),
      ButtonSegment(value: WifiBand.ghz5, label: Text('5 GHz')),
    ],
    selected: {_band},
    onSelectionChanged: (selection) => setState(() => _band = selection.first),
  );

  Widget _buildSearchField() => TextField(
    controller: _searchController,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: 'Cari SSID',
      prefixIcon: const Icon(Icons.search),
      suffixIcon: _searchController.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Hapus pencarian',
              icon: const Icon(Icons.close),
              onPressed: () => setState(_searchController.clear),
            ),
      filled: true,
      fillColor: AppColors.panel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
