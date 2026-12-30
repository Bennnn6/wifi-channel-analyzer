import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../theme/app_theme.dart';
import '../widgets/panel.dart';
import '../widgets/signal_indicator.dart';

/// Halaman Panduan: cara pakai, arti sinyal, istilah, dan cara aplikasi menghitung.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Panduan',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      backgroundColor: context.colors.background,
      scrolledUnderElevation: 0,
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: _sections,
        ),
      ),
    ),
  );

  static const List<Widget> _sections = [
    Panel(
      title: 'Memperbaiki WiFi rumah',
      child: Column(
        children: [
          _Step(
            1,
            'Berdiri di tempat WiFi paling sering dipakai, lalu buka '
            'Ringkasan.',
          ),
          _Step(
            2,
            'Lihat channel yang ditandai "Pilih ini".',
          ),
          _Step(
            3,
            'Di tab Alat, ketuk Buka halaman router. Ganti channel 2.4 GHz ke '
            'nomor itu dan pakai lebar 20 MHz.',
          ),
          _Step(
            4,
            'Scan lagi pada jam sibuk. Bila hasilnya masih sama, biarkan.',
          ),
        ],
      ),
    ),
    SizedBox(height: 12),
    Panel(
      title: 'Arti kekuatan sinyal',
      subtitle: 'Diukur dalam dBm. Makin dekat ke 0, makin kuat.',
      child: _SignalGuide(),
    ),
    SizedBox(height: 12),
    Panel(
      title: 'Mencari titik lemah',
      child: Text(
        'Buka tab Alat, lalu catat sinyal di tiap ruangan. Aplikasi '
        'mengurutkannya dari yang terlemah, jadi kelihatan ruangan mana yang '
        'perlu diperkuat.',
      ),
    ),
    SizedBox(height: 12),
    _Fold(
      title: 'Istilah',
      children: [
        _Term(
          'Channel',
          'Jalur radio yang dipakai router. Bila banyak router di jalur yang '
              'sama, semuanya jadi lebih lambat.',
        ),
        _Term(
          '2.4 GHz dan 5 GHz',
          '2.4 GHz menjangkau lebih jauh tetapi ramai. 5 GHz lebih cepat '
              'dan lebih sepi, tetapi mudah terhalang tembok.',
        ),
        _Term(
          'Lebar channel',
          'Makin lebar makin cepat, tetapi makin banyak jalur yang terpakai. '
              'Umumnya 20 MHz untuk 2.4 GHz dan 80 MHz untuk 5 GHz.',
        ),
        _Term(
          'Kenapa 1, 6, dan 11',
          'Di 2.4 GHz hanya tiga channel ini yang tidak saling bertumpuk. '
              'Channel lain mengganggu dua kelompok sekaligus.',
        ),
        _Term(
          'DFS',
          'Channel 5 GHz nomor 52 sampai 144 yang dipakai bersama radar. '
              'Router harus pindah bila radar terdeteksi, jadi tidak '
              'disarankan otomatis.',
        ),
        _Term(
          'BSSID',
          'Alamat unik pemancar WiFi. Satu router biasanya punya satu untuk '
              'tiap pita.',
        ),
      ],
    ),
    SizedBox(height: 12),
    _Fold(
      title: 'Cara aplikasi menghitung',
      children: [
        Text(
          'Setiap jaringan menambah skor pada channel yang disentuhnya. '
          'Yang kuat dan bertumpuk penuh menambah paling banyak. Channel '
          'dengan skor terkecil disarankan. Sinyal yang dipakai adalah '
          'rata-rata empat scan terakhir.',
        ),
        SizedBox(height: 10),
        Text(
          'WiFi yang sedang kamu pakai tidak dihitung sebagai gangguan. '
          'Untuk router lain milikmu, ketuk namanya di tab Jaringan lalu '
          'aktifkan "Ini router saya".',
        ),
        SizedBox(height: 10),
        Text(
          'Android membatasi 4 scan per 2 menit, jadi scan otomatis berjalan '
          'tiap 30 detik. Gangguan dari microwave atau Bluetooth tidak '
          'terlihat oleh scan WiFi.',
        ),
      ],
    ),
  ];
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.text);

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 26,
          child: Text(
            '$number',
            style: TextStyle(
              color: context.colors.trace,
              fontSize: 18,
              height: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _SignalGuide extends StatelessWidget {
  const _SignalGuide();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final level in SignalLevel.values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SignalBars(level: level),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${level.label}, ${level.range}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      _usage(level),
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );

  static String _usage(SignalLevel level) => switch (level) {
    SignalLevel.veryStrong => 'Lancar untuk semua kebutuhan.',
    SignalLevel.strong => 'Cukup untuk video call dan streaming HD.',
    SignalLevel.fair => 'Browsing masih nyaman, video call bisa putus.',
    SignalLevel.weak => 'Lambat dan mudah terputus.',
  };
}

/// Panel yang isinya baru terlihat setelah diketuk.
class _Fold extends StatelessWidget {
  const _Fold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: ExpansionTile(
      shape: const Border(),
      title: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _Term extends StatelessWidget {
  const _Term(this.name, this.meaning);

  final String name;
  final String meaning;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(meaning, style: TextStyle(color: context.colors.textMuted)),
      ],
    ),
  );
}
