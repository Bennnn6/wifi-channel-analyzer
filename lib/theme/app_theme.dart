import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/channel_analyzer.dart';

/// Warna aplikasi untuk mode terang dan gelap.
///
/// Tiap warna punya satu arti: biru untuk data dan tombol, amber untuk
/// rekomendasi, ungu untuk WiFi milik pengguna.
class AppColors {
  const AppColors._({
    required this.background,
    required this.panel,
    required this.panelRaised,
    required this.grid,
    required this.text,
    required this.textMuted,
    required this.trace,
    required this.traceSoft,
    required this.traceMuted,
    required this.onTrace,
    required this.highlight,
    required this.highlightSoft,
    required this.highlightText,
    required this.own,
    required this.ownText,
    required this.good,
    required this.fairlyGood,
    required this.caution,
    required this.warning,
    required this.critical,
  });

  static const light = AppColors._(
    background: Color(0xFFF1F3F5),
    panel: Color(0xFFFFFFFF),
    panelRaised: Color(0xFFEEF1F4),
    grid: Color(0xFFE1E6EA),
    text: Color(0xFF1B2126),
    textMuted: Color(0xFF5F6B75),
    trace: Color(0xFF1B78AD),
    traceSoft: Color(0xFFE3F0F8),
    traceMuted: Color(0xFF9AA7B1),
    onTrace: Color(0xFFFFFFFF),
    highlight: Color(0xFFC27C0E),
    highlightSoft: Color(0xFFFBF0DC),
    highlightText: Color(0xFF8F5A00),
    own: Color(0xFF7A57D1),
    ownText: Color(0xFF6642C2),
    good: Color(0xFF17905A),
    fairlyGood: Color(0xFF5A8F1E),
    caution: Color(0xFFB98200),
    warning: Color(0xFFD65A1A),
    critical: Color(0xFFCB3550),
  );

  static const dark = AppColors._(
    background: Color(0xFF0F1920),
    panel: Color(0xFF16222C),
    panelRaised: Color(0xFF20303C),
    grid: Color(0xFF2B3D4A),
    text: Color(0xFFE4ECF1),
    textMuted: Color(0xFF9DB0BD),
    trace: Color(0xFF3FA7D6),
    traceSoft: Color(0xFF1D3645),
    traceMuted: Color(0xFF55707F),
    onTrace: Color(0xFF06202C),
    highlight: Color(0xFFC98A12),
    highlightSoft: Color(0xFF3A2F18),
    highlightText: Color(0xFFF0BC55),
    own: Color(0xFF9A7BE0),
    ownText: Color(0xFFB9A2F0),
    good: Color(0xFF35B779),
    fairlyGood: Color(0xFF9BC04A),
    caution: Color(0xFFD9A520),
    warning: Color(0xFFE8743B),
    critical: Color(0xFFE0566A),
  );

  final Color background;
  final Color panel;
  final Color panelRaised;
  final Color grid;
  final Color text;
  final Color textMuted;
  final Color trace;
  final Color traceSoft;
  final Color traceMuted;
  final Color onTrace;
  final Color highlight;
  final Color highlightSoft;
  final Color highlightText;
  final Color own;
  final Color ownText;
  final Color good;
  final Color fairlyGood;
  final Color caution;
  final Color warning;
  final Color critical;

  Color signal(SignalLevel level) => switch (level) {
    SignalLevel.veryStrong => good,
    SignalLevel.strong => fairlyGood,
    SignalLevel.fair => warning,
    SignalLevel.weak => critical,
  };

  Color load(ChannelLoad load) => switch (load) {
    ChannelLoad.empty || ChannelLoad.light => good,
    ChannelLoad.moderate => caution,
    ChannelLoad.heavy => critical,
  };
}

extension AppColorsContext on BuildContext {
  /// Warna yang sesuai dengan mode terang atau gelap saat ini.
  AppColors get colors => Theme.of(this).brightness == Brightness.dark
      ? AppColors.dark
      : AppColors.light;
}

/// Angka dengan lebar tetap supaya nilai dBm tidak bergeser saat diperbarui.
const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? AppColors.dark
      : AppColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.light.trace,
        brightness: brightness,
      ).copyWith(
        surface: colors.background,
        onSurface: colors.text,
        onSurfaceVariant: colors.textMuted,
        primary: colors.trace,
        onPrimary: colors.onTrace,
        outlineVariant: colors.grid,
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: colors.background,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.panel,
      indicatorColor: colors.traceSoft,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
