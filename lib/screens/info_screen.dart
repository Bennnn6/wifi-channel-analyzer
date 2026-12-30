import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../theme/app_theme.dart';
import '../widgets/panel.dart';
import '../widgets/signal_indicator.dart';

/// Tab 3: arti RSSI, tips memilih channel, dan cara aplikasi menghitung.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      _Section(
        title: 'Arti nilai RSSI',
        children: [
          const Text('RSSI selalu negatif. Makin dekat ke 0, makin kuat.'),
          const SizedBox(height: 8),
          for (final level in SignalLevel.values) _SignalRow(level: level),
        ],
      ),
      const SizedBox(height: 8),
      const _Section(
        title: 'Tips memilih channel',
        children: [
          _Tip(
            'Di 2.4 GHz pakai channel 1, 6, atau 11 dengan lebar 20 MHz. '
            'Channel di antaranya mengganggu dua channel sekaligus.',
          ),
          _Tip(
            'Pakai 5 GHz untuk perangkat yang dekat dengan router. Channelnya '
            'lebih banyak, tetapi jangkauannya lebih pendek.',
          ),
          _Tip(
            'Router yang sedang dipakai otomatis tidak dihitung sebagai '
            'interferensi. Untuk router sendiri yang lain, ketuk kartunya '
            'lalu aktifkan "Ini router saya".',
          ),
          _Tip(
            'Scan di tempat WiFi paling sering dipakai, lalu ulangi pada jam '
            'sibuk. Kondisinya bisa berbeda.',
          ),
          _Tip(
            'Scan hanya melihat jaringan WiFi. Gangguan dari microwave atau '
            'Bluetooth tidak ikut terbaca.',
          ),
        ],
      ),
      const SizedBox(height: 8),
      const _Section(
        title: 'Mencari titik sinyal lemah',
        children: [
          Text(
            'Buka Dashboard lalu berjalan pelan keliling ruangan. Grafik di '
            'kartu "Tersambung ke" mengikuti sinyal tiap 2 detik dan tidak '
            'kena batas scan. Bila garisnya turun di bawah -67 dBm, titik itu '
            'kurang nyaman untuk video call.',
          ),
        ],
      ),
      const SizedBox(height: 8),
      const _Section(
        title: 'Cara menghitung rekomendasi',
        children: [
          Text(
            'Setiap AP menambah skor pada channel yang disentuh spektrumnya. '
            'AP yang kuat dan overlap penuh menambah skor paling besar. '
            'Channel dengan skor terkecil direkomendasikan. RSSI yang dipakai '
            'adalah rata-rata empat scan terakhir.',
          ),
          SizedBox(height: 8),
          Text(
            'Kandidat 2.4 GHz adalah channel 1, 6, dan 11. Kandidat 5 GHz '
            'adalah channel non-DFS: 36 sampai 48 dan 149 sampai 161. '
            'Ketersediaannya mengikuti router dan setelan negaranya.',
          ),
        ],
      ),
      const SizedBox(height: 8),
      const _Section(
        title: 'Batas scan Android',
        children: [
          Text(
            'Android mengizinkan 4 scan per 2 menit untuk aplikasi yang sedang '
            'dibuka. Auto-refresh berjalan tiap 30 detik agar tetap di dalam '
            'batas itu.',
          ),
          SizedBox(height: 8),
          Text(
            'Untuk pengujian, batas ini bisa dimatikan di Opsi pengembang, '
            'pada setelan pembatasan scan Wi-Fi. Aplikasi tetap memakai '
            'jatah 4 scan per 2 menit.',
          ),
        ],
      ),
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

class _SignalRow extends StatelessWidget {
  const _SignalRow({required this.level});

  final SignalLevel level;

  @override
  Widget build(BuildContext context) {
    final usage = switch (level) {
      SignalLevel.veryStrong => 'Lancar untuk semua kebutuhan.',
      SignalLevel.strong => 'Cukup untuk video call dan streaming HD.',
      SignalLevel.fair => 'Browsing masih nyaman, video call bisa putus.',
      SignalLevel.weak => 'Lambat dan mudah terputus.',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SignalBars(level: level),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${level.label}: ${level.range}'),
                Text(usage, style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check, size: 18, color: AppColors.trace),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
