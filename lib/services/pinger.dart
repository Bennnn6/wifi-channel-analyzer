import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/ping_result.dart';

/// Menjalankan perintah `ping` bawaan Android.
class Pinger {
  const Pinger();

  /// [timeoutSeconds] adalah batas tunggu tiap jawaban.
  Future<PingResult> ping(
    String host, {
    required int count,
    required int timeoutSeconds,
  }) async {
    try {
      final result = await Process.run('/system/bin/ping', [
        '-c', '$count',
        '-i', '0.3', // jeda antar-ping dalam detik
        '-W', '$timeoutSeconds',
        host,
      ]);
      return PingResult.parse('${result.stdout}');
    } on ProcessException catch (error) {
      debugPrint('Ping $host tidak bisa dijalankan: $error');
      return PingResult.unreachable;
    }
  }
}
