import 'dart:math' as math;

import '../models/wifi_ap.dart';

/// Tingkat kepadatan sebuah channel, diturunkan dari skor interferensinya.
enum ChannelLoad {
  empty('Kosong'),
  light('Sepi'),
  moderate('Sedang'),
  heavy('Padat');

  const ChannelLoad(this.label);

  final String label;
}

/// Statistik satu channel 20 MHz.
class ChannelStat {
  const ChannelStat({
    required this.channel,
    required this.apCount,
    required this.overlapCount,
    required this.strongestRssi,
    required this.score,
  });

  final int channel;

  /// Jumlah AP yang channel primernya persis di sini.
  final int apCount;

  /// Jumlah AP yang spektrumnya menyentuh channel ini, termasuk [apCount].
  final int overlapCount;

  /// RSSI terkuat di antara AP yang overlap, atau `null` bila tidak ada.
  final int? strongestRssi;

  /// Skor interferensi. Makin kecil makin baik.
  final double score;

  /// Skor saat channel mulai tergolong padat.
  static const heavyScore = 3.0;

  ChannelLoad get load {
    if (overlapCount == 0) return ChannelLoad.empty;
    if (score < 1) return ChannelLoad.light;
    if (score < heavyScore) return ChannelLoad.moderate;
    return ChannelLoad.heavy;
  }

  /// Tingkat keterisian untuk visual, dari 0 (kosong) sampai 1 (padat).
  double get fill => math.min(1.0, score / heavyScore);
}

/// Hasil analisis satu pita frekuensi.
class BandAnalysis {
  const BandAnalysis({
    required this.band,
    required this.channels,
    required this.ranking,
    required this.busiest,
  });

  final WifiBand band;

  /// Semua channel pada pita ini, urut nomor channel.
  final List<ChannelStat> channels;

  /// Kandidat channel, urut dari yang paling direkomendasikan.
  final List<ChannelStat> ranking;

  /// Channel dengan AP terbanyak, atau `null` bila pita ini kosong.
  final ChannelStat? busiest;

  ChannelStat get recommended => ranking.first;

  /// Kandidat lain yang skornya praktis sama dengan [recommended].
  ///
  /// Selisih sekecil ini bisa berbalik di scan berikutnya, jadi bukan alasan
  /// untuk pindah channel.
  List<ChannelStat> get equivalents => [
    for (final stat in ranking.skip(1))
      if (stat.score - recommended.score < 0.1) stat,
  ];

  ChannelStat statFor(int channel) =>
      channels.firstWhere((stat) => stat.channel == channel);
}

/// Menghitung kepadatan channel dan memilih channel terbaik.
///
/// Setiap AP menyumbang `porsi overlap x (0.3 + 0.7 x kekuatan)` ke setiap
/// channel yang disentuhnya. Bobot tetap 0.3 mewakili jumlah AP, sedangkan
/// bobot 0.7 mewakili RSSI (-95 dBm = 0, -35 dBm = 1).
class ChannelAnalyzer {
  const ChannelAnalyzer();

  /// Tiga channel 20 MHz yang tidak saling overlap di 2.4 GHz.
  static const nonOverlapping24 = [1, 6, 11];

  /// Channel 5 GHz tanpa kewajiban DFS (deteksi radar).
  static const nonDfs5 = [36, 40, 44, 48, 149, 153, 157, 161];

  static final List<int> _channels24 = [for (var ch = 1; ch <= 13; ch++) ch];

  static final List<int> _channels5 = [
    for (var ch = 36; ch <= 64; ch += 4) ch,
    for (var ch = 100; ch <= 144; ch += 4) ch,
    for (var ch = 149; ch <= 165; ch += 4) ch,
  ];

  /// Channel yang perlu digambar di grafik.
  ///
  /// Kelompok DFS 5 GHz tanpa AP dilewati supaya grafiknya muat di layar.
  static List<int> chartChannels(
    BandAnalysis analysis,
    Iterable<WifiAp> accessPoints,
  ) {
    final channels = [for (final stat in analysis.channels) stat.channel];
    if (analysis.band == WifiBand.ghz24) return channels;

    bool isUsed(FrequencySpan range) => accessPoints.any(
      (ap) => ap.occupiedSpans.any((span) => span.overlapMhz(range) > 0),
    );
    final showLowDfs = isUsed(const FrequencySpan(5250, 5330));
    final showHighDfs = isUsed(const FrequencySpan(5490, 5730));

    return [
      for (final channel in channels)
        if (channel < 52 ||
            channel > 144 ||
            (channel <= 64 ? showLowDfs : showHighDfs))
          channel,
    ];
  }

  BandAnalysis analyze(WifiBand band, Iterable<WifiAp> accessPoints) {
    assert(band == WifiBand.ghz24 || band == WifiBand.ghz5);
    final aps = accessPoints.where((ap) => ap.band == band).toList();
    final is24 = band == WifiBand.ghz24;

    // Channel di luar daftar baku (misalnya 14 atau 169) ikut bila terdeteksi.
    final numbers = <int>{
      ...is24 ? _channels24 : _channels5,
      for (final ap in aps) ?ap.channel,
    }.toList()..sort();

    final stats = [for (final ch in numbers) _statFor(ch, band, aps)];
    final byChannel = {for (final stat in stats) stat.channel: stat};

    final candidates = is24 ? nonOverlapping24 : nonDfs5;
    final ranking = [for (final ch in candidates) byChannel[ch]!]
      ..sort((a, b) {
        final byScore = a.score.compareTo(b.score);
        if (byScore != 0) return byScore;
        // Router 5 GHz umumnya memakai 80 MHz, jadi bila skor channel seri,
        // pilih yang seluruh blok 80 MHz-nya lebih lengang.
        final byBlock = is24
            ? 0
            : _blockScore(a.channel, byChannel)
                .compareTo(_blockScore(b.channel, byChannel));
        return byBlock != 0 ? byBlock : a.channel.compareTo(b.channel);
      });

    return BandAnalysis(
      band: band,
      channels: List.unmodifiable(stats),
      ranking: List.unmodifiable(ranking),
      busiest: _findBusiest(stats),
    );
  }

  ChannelStat _statFor(int channel, WifiBand band, List<WifiAp> aps) {
    final center = frequencyFromChannel(channel, band).toDouble();
    final target = FrequencySpan.centered(center, 20);

    var apCount = 0;
    var overlapCount = 0;
    var score = 0.0;
    int? strongest;

    for (final ap in aps) {
      if (ap.channel == channel) apCount++;

      final overlapMhz = ap.occupiedSpans.fold<double>(
        0,
        (sum, span) => sum + span.overlapMhz(target),
      );
      if (overlapMhz <= 0) continue;

      overlapCount++;
      strongest = math.max(strongest ?? ap.rssi, ap.rssi);
      final strength = ((ap.rssi + 95) / 60).clamp(0.0, 1.0);
      score += math.min(1.0, overlapMhz / 20) * (0.3 + 0.7 * strength);
    }

    return ChannelStat(
      channel: channel,
      apCount: apCount,
      overlapCount: overlapCount,
      strongestRssi: strongest,
      score: score,
    );
  }

  double _blockScore(int channel, Map<int, ChannelStat> byChannel) {
    final first = channel < 100 ? 36 : 149;
    var total = 0.0;
    for (var ch = first; ch < first + 16; ch += 4) {
      total += byChannel[ch]!.score;
    }
    return total;
  }

  ChannelStat? _findBusiest(List<ChannelStat> stats) {
    ChannelStat? busiest;
    for (final stat in stats) {
      if (stat.apCount == 0) continue;
      if (busiest == null ||
          stat.apCount > busiest.apCount ||
          (stat.apCount == busiest.apCount && stat.score > busiest.score)) {
        busiest = stat;
      }
    }
    return busiest;
  }
}
