import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/ping_result.dart';
import '../services/network_check.dart';
import '../theme/app_theme.dart';
import 'panel.dart';

/// Mencari letak masalah: dari HP ke router, atau dari router ke internet.
class NetworkCheckCard extends StatelessWidget {
  const NetworkCheckCard({required this.check, super.key});

  final NetworkCheck check;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: check,
    builder: (context, _) {
      final verdict = check.verdict;
      return Panel(
        title: 'Internet lambat?',
        subtitle: 'Cari tahu masalahnya di WiFi atau di penyedia internet.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (check.isRunning) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 14),
            ] else if (verdict != null) ...[
              _Verdict(verdict: verdict),
              const SizedBox(height: 14),
              _Hop(label: 'HP ke router', result: check.router!),
              _Hop(label: 'HP ke internet', result: check.internet!),
              if (!check.router!.isReachable && check.internet!.isReachable)
                Text(
                  'Router ini tidak menjawab ping. Itu wajar pada sebagian '
                  'router dan hotspot laptop.',
                  style: TextStyle(
                    color: context.colors.textMuted,
                    fontSize: 13,
                  ),
                ),
              const SizedBox(height: 14),
            ],
            FilledButton(
              onPressed: check.isRunning ? null : () => unawaited(check.run()),
              child: Text(
                check.isRunning
                    ? 'Mengecek...'
                    : verdict == null
                    ? 'Cek koneksi'
                    : 'Cek lagi',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Matikan data seluler dulu supaya hasilnya akurat.',
              style: TextStyle(color: context.colors.textMuted, fontSize: 13),
            ),
          ],
        ),
      );
    },
  );
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.verdict});

  final NetworkVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final isGood = verdict == NetworkVerdict.good;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isGood ? Icons.check_circle : Icons.error,
          color: isGood ? context.colors.good : context.colors.warning,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                verdict.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(verdict.advice),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hop extends StatelessWidget {
  const _Hop({required this.label, required this.result});

  final String label;
  final PingResult result;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: context.colors.textMuted),
          ),
        ),
        Text(
          result.label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    ),
  );
}
