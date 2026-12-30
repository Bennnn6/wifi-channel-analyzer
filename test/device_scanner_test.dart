import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_channel_analyzer/models/network_device.dart';
import 'package:wifi_channel_analyzer/services/device_scanner.dart';
import 'package:wifi_channel_analyzer/services/device_settings.dart';

class _FakeSettings extends DeviceSettings {
  const _FakeSettings(this.address);

  final String? address;

  @override
  Future<String?> localAddress() async => address;

  @override
  Future<String?> gateway() async => address == null ? null : '192.168.1.1';
}

class _FakeProbe extends DeviceProbe {
  const _FakeProbe();

  @override
  Future<DeviceKind?> identify(String address) async => switch (address) {
    '192.168.1.7' => DeviceKind.computer,
    '192.168.1.200' => DeviceKind.unknown,
    _ => null,
  };

  @override
  Future<String?> nameOf(String address) async =>
      address == '192.168.1.7' ? 'laptop' : null;
}

void main() {
  test('router dan HP ini selalu ada, lalu perangkat lain urut alamat', () async {
    final scanner = DeviceScanner(
      settings: const _FakeSettings('192.168.1.50'),
      probe: const _FakeProbe(),
    );
    await scanner.run();

    expect(scanner.devices?.map((device) => device.address), [
      '192.168.1.1',
      '192.168.1.50',
      '192.168.1.7',
      '192.168.1.200',
    ]);
    expect(scanner.devices?.map((device) => device.title), [
      'Router',
      'HP ini',
      'laptop',
      'Perangkat lain',
    ]);
    expect(scanner.progress, 1);
    expect(scanner.isRunning, isFalse);
  });

  test('tanpa WiFi pencarian dinyatakan gagal', () async {
    final scanner = DeviceScanner(
      settings: const _FakeSettings(null),
      probe: const _FakeProbe(),
    );
    await scanner.run();
    expect(scanner.hasFailed, isTrue);
    expect(scanner.devices, isNull);
  });

  test('alamat yang diperiksa hanya satu rentang', () {
    final hosts = DeviceScanner.neighborsOf('10.0.3.9');
    expect(hosts, hasLength(254));
    expect(hosts.first, '10.0.3.1');
    expect(hosts.last, '10.0.3.254');
  });

  test('nama dari router dirapikan', () {
    expect(DeviceProbe.cleanName('laptop.lan', '10.0.0.2'), 'laptop');
    expect(DeviceProbe.cleanName('10.0.0.2', '10.0.0.2'), isNull);
    expect(DeviceProbe.cleanName('', '10.0.0.2'), isNull);
  });
}
