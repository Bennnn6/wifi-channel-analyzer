import '../models/wifi_ap.dart';
import 'channel_analyzer.dart';

enum ChannelVerdict {
  /// Channel saat ini sudah termasuk pilihan terbaik.
  keep,

  /// Channel 2.4 GHz di luar 1, 6, dan 11.
  misaligned,

  /// Ada channel lain yang jauh lebih lengang.
  crowded,
}

/// Saran untuk channel yang sedang dipakai router sendiri.
class ChannelAdvice {
  const ChannelAdvice(this.verdict, this.current, this.recommended);

  final ChannelVerdict verdict;
  final int current;
  final int recommended;

  /// Pindah channel baru disarankan bila skornya turun minimal sebesar ini,
  /// supaya selisih kecil akibat naik turunnya sinyal tidak dianggap penting.
  static const _minimumGain = 0.5;

  /// [analysis] harus sudah mengecualikan router sendiri.
  static ChannelAdvice? evaluate(int channel, BandAnalysis analysis) {
    final current = analysis.channels
        .where((stat) => stat.channel == channel)
        .firstOrNull;
    if (current == null) return null;

    final best = analysis.recommended;
    final verdict =
        analysis.band == WifiBand.ghz24 &&
            !ChannelAnalyzer.nonOverlapping24.contains(channel)
        ? ChannelVerdict.misaligned
        : current.score - best.score >= _minimumGain
        ? ChannelVerdict.crowded
        : ChannelVerdict.keep;
    return ChannelAdvice(verdict, channel, best.channel);
  }

  String get message => switch (verdict) {
    ChannelVerdict.keep => 'Channel $current sudah cocok, tidak perlu pindah.',
    ChannelVerdict.misaligned =>
      'Channel $current di luar 1, 6, dan 11, jadi overlap dengan channel '
          'tetangga. Pindahkan router ke channel $recommended.',
    ChannelVerdict.crowded =>
      'Channel $current lebih ramai. Channel $recommended lebih lengang untuk '
          'router ini.',
  };
}
