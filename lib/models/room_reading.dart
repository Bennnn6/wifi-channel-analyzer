import 'wifi_ap.dart';

/// Sinyal WiFi yang dicatat pengguna di satu ruangan.
class RoomReading {
  const RoomReading({
    required this.room,
    required this.ssid,
    required this.rssi,
    required this.measuredAt,
  });

  factory RoomReading.fromJson(Map<String, Object?> json) => RoomReading(
    room: json['room']! as String,
    ssid: json['ssid']! as String,
    rssi: json['rssi']! as int,
    measuredAt: DateTime.parse(json['measuredAt']! as String),
  );

  final String room;
  final String ssid;
  final int rssi;
  final DateTime measuredAt;

  SignalLevel get level => SignalLevel.fromRssi(rssi);

  Map<String, Object?> toJson() => {
    'room': room,
    'ssid': ssid,
    'rssi': rssi,
    'measuredAt': measuredAt.toIso8601String(),
  };
}
