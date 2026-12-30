import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/room_reading.dart';
import '../models/wifi_ap.dart';

/// Penyimpanan catatan ruangan di HP.
class RoomStore {
  const RoomStore();

  static const _key = 'room_readings';

  Future<List<RoomReading>> load() async {
    final entries = await SharedPreferencesAsync().getStringList(_key) ?? [];
    return [
      for (final entry in entries)
        RoomReading.fromJson(jsonDecode(entry) as Map<String, Object?>),
    ];
  }

  Future<void> save(List<RoomReading> readings) =>
      SharedPreferencesAsync().setStringList(_key, [
        for (final reading in readings) jsonEncode(reading.toJson()),
      ]);
}

/// Catatan sinyal tiap ruangan, urut dari yang terlemah.
class RoomLog extends ChangeNotifier {
  RoomLog({this._store = const RoomStore()});

  final RoomStore _store;
  List<RoomReading> _readings = const [];
  bool _disposed = false;

  List<RoomReading> get readings => _readings;

  /// Ruangan yang sinyalnya di bawah kategori Kuat.
  List<RoomReading> get weakRooms => [
    for (final reading in _readings)
      if (reading.level.bars < SignalLevel.strong.bars) reading,
  ];

  Future<void> load() async {
    try {
      _set(await _store.load());
    } catch (error) {
      // Catatan rusak atau penyimpanan bermasalah tidak boleh menggagalkan
      // aplikasi. Daftar dimulai dari kosong.
      debugPrint('Gagal memuat catatan ruangan: $error');
    }
  }

  /// Mencatat ruangan. Nama yang sama menimpa catatan lamanya.
  Future<void> add(RoomReading reading) async {
    _set([..._without(reading.room), reading]);
    await _store.save(_readings);
  }

  Future<void> remove(RoomReading reading) async {
    _set(_without(reading.room));
    await _store.save(_readings);
  }

  List<RoomReading> _without(String room) => [
    for (final reading in _readings)
      if (reading.room.toLowerCase() != room.toLowerCase()) reading,
  ];

  void _set(List<RoomReading> readings) {
    if (_disposed) return;
    _readings = List.unmodifiable(
      readings.toList()..sort((a, b) => a.rssi.compareTo(b.rssi)),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
