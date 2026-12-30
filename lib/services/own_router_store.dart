import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pilihan "router saya" agar tetap berlaku setelah aplikasi ditutup.
class OwnRouterStore {
  const OwnRouterStore();

  static const _key = 'own_router_choices';

  /// BSSID ke pilihan pengguna: `true` router sendiri, `false` bukan.
  Future<Map<String, bool>> load() async {
    final entries = await SharedPreferencesAsync().getStringList(_key) ?? [];
    return {
      for (final entry in entries) entry.substring(1): entry.startsWith('+'),
    };
  }

  Future<void> save(Map<String, bool> choices) =>
      SharedPreferencesAsync().setStringList(_key, [
        for (final MapEntry(key: bssid, value: own) in choices.entries)
          '${own ? '+' : '-'}$bssid',
      ]);
}
