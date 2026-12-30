import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/network_device.dart';
import 'device_settings.dart';
import 'pinger.dart';

/// Memeriksa satu alamat: apakah ada perangkatnya, jenisnya, dan namanya.
class DeviceProbe {
  const DeviceProbe();

  /// Port berbagi file, umumnya terbuka di komputer.
  static const _fileSharingPort = 445;

  /// Port sinkronisasi yang selalu terbuka di iPhone dan iPad.
  static const _appleSyncPort = 62078;

  static const _connectionRefused = 111;
  static const _portTimeout = Duration(milliseconds: 700);

  /// Mengembalikan jenis perangkat, atau `null` bila tidak ada yang menjawab.
  Future<DeviceKind?> identify(String address) async {
    final (ping, apple, computer) = await (
      const Pinger().ping(address, count: 1, timeoutSeconds: 1),
      _checkPort(address, _appleSyncPort),
      _checkPort(address, _fileSharingPort),
    ).wait;

    if (apple == _PortReply.open) return DeviceKind.apple;
    if (computer == _PortReply.open) return DeviceKind.computer;
    // Sambungan yang ditolak tetap membuktikan ada perangkat di alamat itu.
    final hasDevice =
        ping.isReachable ||
        apple == _PortReply.refused ||
        computer == _PortReply.refused;
    return hasDevice ? DeviceKind.unknown : null;
  }

  Future<String?> nameOf(String address) async {
    try {
      final result = await InternetAddress(
        address,
      ).reverse().timeout(const Duration(seconds: 2));
      return cleanName(result.host, address);
    } on SocketException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  /// Membuang akhiran domain. Alamat IP yang dikembalikan apa adanya berarti
  /// router tidak mengenal nama perangkatnya.
  static String? cleanName(String host, String address) {
    if (host.isEmpty || host == address) return null;
    return host.split('.').first;
  }

  Future<_PortReply> _checkPort(String address, int port) async {
    try {
      final socket = await Socket.connect(address, port, timeout: _portTimeout);
      socket.destroy();
      return _PortReply.open;
    } on SocketException catch (error) {
      return error.osError?.errorCode == _connectionRefused
          ? _PortReply.refused
          : _PortReply.silent;
    }
  }
}

enum _PortReply { open, refused, silent }

/// Mencari perangkat lain yang memakai WiFi yang sama.
class DeviceScanner extends ChangeNotifier {
  DeviceScanner({
    this._settings = const DeviceSettings(),
    this._probe = const DeviceProbe(),
  });

  /// Alamat yang diperiksa bersamaan. Lebih banyak membuat jawaban terlewat.
  static const _parallelProbes = 32;

  final DeviceSettings _settings;
  final DeviceProbe _probe;
  List<NetworkDevice>? _devices;
  double _progress = 0;
  bool _isRunning = false;
  bool _hasFailed = false;
  bool _disposed = false;

  /// Hasil terakhir, router dulu lalu urut alamat. `null` sebelum pencarian
  /// pertama selesai.
  List<NetworkDevice>? get devices => _devices;

  /// Kemajuan pencarian dari 0 sampai 1.
  double get progress => _progress;
  bool get isRunning => _isRunning;
  bool get hasFailed => _hasFailed;

  Future<void> run() async {
    if (_isRunning) return;
    _isRunning = true;
    _hasFailed = false;
    _progress = 0;
    _notify();
    try {
      final own = await _settings.localAddress();
      final gateway = await _settings.gateway();
      if (own == null) {
        _hasFailed = true;
      } else {
        _devices = await _search(own, gateway);
      }
    } on Exception catch (error) {
      debugPrint('Pencarian perangkat gagal: $error');
      _hasFailed = true;
    } finally {
      _isRunning = false;
      _notify();
    }
  }

  Future<List<NetworkDevice>> _search(String own, String? gateway) async {
    final hosts = neighborsOf(own);
    final found = <NetworkDevice>[];
    final queue = hosts.iterator;
    var checked = 0;

    Future<void> work() async {
      while (!_disposed && queue.moveNext()) {
        final address = queue.current;
        final reply = await _probe.identify(address);
        final kind = address == gateway
            ? DeviceKind.router
            : address == own
            ? DeviceKind.thisPhone
            : reply;
        if (kind != null) {
          final name = await _probe.nameOf(address);
          found.add(NetworkDevice(address: address, kind: kind, name: name));
        }
        checked++;
        _progress = checked / hosts.length;
        _notify();
      }
    }

    await Future.wait([for (var i = 0; i < _parallelProbes; i++) work()]);

    int rank(NetworkDevice device) => switch (device.kind) {
      DeviceKind.router => 0,
      DeviceKind.thisPhone => 1,
      _ => 2,
    };
    return found..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0
          ? byRank
          : hosts.indexOf(a.address).compareTo(hosts.indexOf(b.address));
    });
  }

  /// Semua alamat yang tiga angka depannya sama dengan [address].
  ///
  /// Router rumah hampir selalu memakai rentang ini. Jaringan besar seperti
  /// kampus sengaja tidak ditelusuri seluruhnya.
  static List<String> neighborsOf(String address) {
    final prefix = address.substring(0, address.lastIndexOf('.'));
    return [for (var host = 1; host <= 254; host++) '$prefix.$host'];
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
