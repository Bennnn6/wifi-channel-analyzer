import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_channel_analyzer/models/ping_result.dart';
import 'package:wifi_channel_analyzer/models/room_reading.dart';
import 'package:wifi_channel_analyzer/services/network_check.dart';
import 'package:wifi_channel_analyzer/services/room_log.dart';

class _MemoryStore extends RoomStore {
  List<RoomReading> saved = const [];

  @override
  Future<List<RoomReading>> load() async => saved;

  @override
  Future<void> save(List<RoomReading> readings) async => saved = readings;
}

RoomReading _reading(String room, int rssi) => RoomReading(
  room: room,
  ssid: 'Rumah',
  rssi: rssi,
  measuredAt: DateTime(2026, 12, 30, 10),
);

void main() {
  group('membaca keluaran ping', () {
    test('semua dijawab', () {
      final result = PingResult.parse('''
8 packets transmitted, 8 received, 0% packet loss, time 2114ms
rtt min/avg/max/mdev = 12.101/15.342/20.480/2.810 ms
''');
      expect(result.lossPercent, 0);
      expect(result.averageMs, 15.342);
      expect(result.label, '15 ms');
    });

    test('sebagian hilang', () {
      final result = PingResult.parse('''
8 packets transmitted, 6 received, 25% packet loss, time 2114ms
rtt min/avg/max/mdev = 40.0/80.4/120.0/9.1 ms
''');
      expect(result.label, '80 ms, 25% hilang');
      expect(result.isSluggish(100), isTrue);
    });

    test('tidak dijawab atau gagal dijalankan', () {
      final silent = PingResult.parse(
        '8 packets transmitted, 0 received, 100% packet loss, time 7000ms',
      );
      expect(silent.isReachable, isFalse);
      expect(silent.label, 'Tidak ada jawaban');
      expect(PingResult.parse('').isReachable, isFalse);
    });
  });

  test('letak masalah koneksi', () {
    const fast = PingResult(lossPercent: 0, averageMs: 10);
    const slow = PingResult(lossPercent: 0, averageMs: 400);
    const none = PingResult.unreachable;

    const evaluate = NetworkVerdict.evaluate;
    expect(evaluate(fast, fast), NetworkVerdict.good);
    expect(evaluate(slow, slow), NetworkVerdict.wifiSlow);
    expect(evaluate(fast, slow), NetworkVerdict.internetSlow);
    // Tanpa jawaban router, aplikasi tidak boleh menuduh penyedia internet.
    expect(evaluate(none, slow), NetworkVerdict.slowUnclear);
    expect(evaluate(fast, none), NetworkVerdict.internetDown);
    expect(evaluate(none, none), NetworkVerdict.disconnected);
    // Router yang tidak menjawab ping bukan masalah selama internet jalan.
    expect(evaluate(none, fast), NetworkVerdict.good);
  });

  group('catatan ruangan', () {
    test('urut dari yang terlemah dan nama yang sama ditimpa', () async {
      final store = _MemoryStore();
      final log = RoomLog(store: store);
      await log.add(_reading('Dapur', -50));
      await log.add(_reading('Kamar', -80));
      await log.add(_reading('dapur', -72));

      expect(log.readings.map((reading) => reading.room), ['Kamar', 'dapur']);
      expect(log.weakRooms, hasLength(2));
      expect(store.saved, hasLength(2));

      await log.remove(log.readings.first);
      expect(store.saved.single.room, 'dapur');
    });

    test('bertahan setelah disimpan sebagai JSON', () {
      final copy = RoomReading.fromJson(_reading('Teras', -61).toJson());
      expect(copy.room, 'Teras');
      expect(copy.rssi, -61);
      expect(copy.measuredAt, DateTime(2026, 12, 30, 10));
    });
  });
}
