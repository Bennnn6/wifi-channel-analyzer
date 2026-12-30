import '../models/wifi_ap.dart';

/// Sumbu mendatar spektrum yang melompati rentang channel yang tidak digambar.
///
/// Satu satuan sumbu setara satu nomor channel (5 MHz). Dengan melompati
/// rentang kosong, channel 36 dan 161 bisa tampil dalam satu layar.
class SpectrumAxis {
  factory SpectrumAxis(WifiBand band, Iterable<int> channels) {
    final is24 = band == WifiBand.ghz24;
    // Ruang di kiri dan kanan channel tepi. Di 5 GHz pas setengah dari 20 MHz.
    final margin = is24 ? 3 : 2;
    final channelStep = is24 ? 1 : 4;

    final segments = <_Segment>[];
    final labels = <int, int>{};
    int? previous;
    for (final channel in channels) {
      if (previous != null && channel - previous <= channelStep) {
        final open = segments.last;
        segments.last = _Segment(open.offset, open.start, channel + margin);
      } else {
        final offset = segments.isEmpty ? 0 : segments.last.endOffset;
        segments.add(_Segment(offset, channel - margin, channel + margin));
      }
      labels[segments.last.offset + channel - segments.last.start] = channel;
      previous = channel;
    }
    return SpectrumAxis._(is24 ? 2407 : 5000, segments, labels);
  }

  SpectrumAxis._(this._baseMhz, this._segments, this.labels);

  final int _baseMhz;
  final List<_Segment> _segments;

  /// Nomor channel untuk setiap posisi sumbu yang diberi label.
  final Map<int, int> labels;

  /// Panjang total sumbu.
  int get length => _segments.last.endOffset;

  /// Posisi sambungan antar-rentang, tempat sumbu melompat.
  List<int> get breaks => [
    for (final segment in _segments.skip(1)) segment.offset,
  ];

  double position(double mhz) {
    final channel = (mhz - _baseMhz) / 5;
    final segment = _segments.firstWhere(
      (segment) => channel <= segment.end,
      orElse: () => _segments.last,
    );
    return segment.offset + channel - segment.start;
  }
}

class _Segment {
  const _Segment(this.offset, this.start, this.end);

  final int offset;
  final int start;
  final int end;

  int get endOffset => offset + end - start;
}
