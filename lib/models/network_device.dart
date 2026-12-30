enum DeviceKind {
  router('Router'),
  thisPhone('HP ini'),
  computer('Kemungkinan komputer'),
  apple('Kemungkinan iPhone atau iPad'),
  unknown('Perangkat lain');

  const DeviceKind(this.label);

  final String label;
}

/// Perangkat yang terdeteksi di jaringan WiFi yang sama.
class NetworkDevice {
  const NetworkDevice({required this.address, required this.kind, this.name});

  final String address;
  final DeviceKind kind;

  /// Nama dari router, atau `null` bila router tidak memberikannya.
  final String? name;

  String get title => name ?? kind.label;
}
