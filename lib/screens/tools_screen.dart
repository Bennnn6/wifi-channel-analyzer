import 'package:material_ui/material_ui.dart';

import '../services/connection_monitor.dart';
import '../services/device_scanner.dart';
import '../services/network_check.dart';
import '../services/room_log.dart';
import '../widgets/device_list_card.dart';
import '../widgets/network_check_card.dart';
import '../widgets/room_log_card.dart';

/// Tab Alat: cek koneksi, perangkat di WiFi, dan sinyal tiap ruangan.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({
    required this.check,
    required this.scanner,
    required this.log,
    required this.monitor,
    super.key,
  });

  final NetworkCheck check;
  final DeviceScanner scanner;
  final RoomLog log;
  final ConnectionMonitor monitor;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    children: [
      NetworkCheckCard(check: check),
      const SizedBox(height: 12),
      DeviceListCard(scanner: scanner, monitor: monitor),
      const SizedBox(height: 12),
      RoomLogCard(log: log, monitor: monitor),
    ],
  );
}
