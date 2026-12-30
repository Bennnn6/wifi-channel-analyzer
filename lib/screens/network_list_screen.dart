import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/ap_query.dart';
import '../services/wifi_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ap_card.dart';
import '../widgets/pill_selector.dart';
import '../widgets/scan_status.dart';

/// Tab Jaringan: semua WiFi di sekitar dengan pencarian, filter, dan urutan.
class NetworkListScreen extends StatefulWidget {
  const NetworkListScreen({required this.service, super.key});

  final WifiScannerService service;

  @override
  State<NetworkListScreen> createState() => _NetworkListScreenState();
}

class _NetworkListScreenState extends State<NetworkListScreen> {
  final _searchController = TextEditingController();

  /// `null` berarti semua pita, termasuk 6 GHz.
  WifiBand? _band;
  ApSort _sort = ApSort.signal;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final service = widget.service;
      final all = service.accessPoints;
      final shown = queryAccessPoints(
        all,
        band: _band,
        search: _searchController.text,
        sort: _sort,
      );

      return RefreshIndicator(
        onRefresh: () => service.scan(askPermission: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverList.list(
                children: [
                  ScanStatus(service: service),
                  _buildSearchField(),
                  const SizedBox(height: 10),
                  _buildBandFilter(all),
                  _buildListHeader(shown.length),
                ],
              ),
            ),
            if (shown.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    all.isEmpty
                        ? 'Belum ada jaringan. Ketuk Scan sekarang.'
                        : 'Tidak ada yang cocok. Ubah pencarian atau pilih '
                              'Semua.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.textMuted),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverList.separated(
                itemCount: shown.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) => ApCard(
                  key: ValueKey(shown[index].bssid),
                  ap: shown[index],
                  service: service,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _buildSearchField() => TextField(
    controller: _searchController,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: 'Cari nama WiFi',
      isDense: true,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: _searchController.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Hapus pencarian',
              icon: const Icon(Icons.close),
              onPressed: () => setState(_searchController.clear),
            ),
      filled: true,
      fillColor: context.colors.panel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide.none,
      ),
    ),
  );

  Widget _buildBandFilter(List<WifiAp> all) {
    int count(WifiBand band) => all.where((ap) => ap.band == band).length;
    return PillSelector<WifiBand?>(
      options: [
        (null, 'Semua ${all.length}'),
        for (final band in [WifiBand.ghz24, WifiBand.ghz5])
          (band, '${band.label}: ${count(band)}'),
      ],
      selected: _band,
      onSelected: (band) => setState(() => _band = band),
    );
  }

  Widget _buildListHeader(int count) => Row(
    children: [
      Expanded(
        child: Text(
          '$count jaringan',
          style: TextStyle(color: context.colors.textMuted),
        ),
      ),
      PopupMenuButton<ApSort>(
        tooltip: 'Urutkan daftar',
        initialValue: _sort,
        onSelected: (sort) => setState(() => _sort = sort),
        itemBuilder: (_) => [
          for (final sort in ApSort.values)
            PopupMenuItem(value: sort, child: Text(sort.label)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sort, size: 18, color: context.colors.trace),
              const SizedBox(width: 6),
              Text(
                'Urut: ${_sort.label}',
                style: TextStyle(color: context.colors.trace),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
