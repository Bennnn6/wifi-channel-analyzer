import 'package:material_ui/material_ui.dart';

import '../models/wifi_ap.dart';
import '../services/channel_analyzer.dart';

/// Palet gelap bergaya layar spectrum analyzer: dasar biru baja, jejak cyan
/// untuk data, dan amber khusus untuk rekomendasi atau pilihan aktif.
abstract final class AppColors {
  static const background = Color(0xFF0F1920);
  static const panel = Color(0xFF16222C);
  static const panelRaised = Color(0xFF20303C);
  static const grid = Color(0xFF2B3D4A);
  static const text = Color(0xFFE4ECF1);
  static const textMuted = Color(0xFF9DB0BD);

  static const trace = Color(0xFF3FA7D6);
  static const traceMuted = Color(0xFF55707F);
  static const highlight = Color(0xFFC98A12);
  static const highlightText = Color(0xFFF0BC55);

  static const good = Color(0xFF35B779);
  static const caution = Color(0xFFD9A520);
  static const warning = Color(0xFFE8743B);
  static const critical = Color(0xFFE0566A);
}

extension SignalLevelColor on SignalLevel {
  Color get color => switch (this) {
    SignalLevel.veryStrong => AppColors.good,
    SignalLevel.strong => AppColors.caution,
    SignalLevel.fair => AppColors.warning,
    SignalLevel.weak => AppColors.critical,
  };
}

extension ChannelLoadColor on ChannelLoad {
  Color get color => switch (this) {
    ChannelLoad.empty || ChannelLoad.light => AppColors.good,
    ChannelLoad.moderate => AppColors.caution,
    ChannelLoad.heavy => AppColors.critical,
  };
}

/// Angka dengan lebar tetap supaya nilai dBm tidak bergeser saat diperbarui.
const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.trace,
        brightness: Brightness.dark,
      ).copyWith(
        surface: AppColors.background,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textMuted,
        primary: AppColors.trace,
        outlineVariant: AppColors.grid,
      );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.panel,
      indicatorColor: AppColors.panelRaised,
    ),
  );
}
