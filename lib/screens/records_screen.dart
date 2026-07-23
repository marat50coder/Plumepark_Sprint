import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class _Rank {
  final String name;
  final int threshold;
  const _Rank(this.name, this.threshold);
}

const _ranks = <_Rank>[
  _Rank('Chick', 0),
  _Rank('Runner', 100),
  _Rank('Sprinter', 300),
  _Rank('Pro Escapee', 700),
  _Rank('Park Master', 1500),
  _Rank('Legend', 3000),
];

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  String _time(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '$m:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = GameStore.instance;
    final score = s.highScore;
    var rankIndex = 0;
    for (int i = 0; i < _ranks.length; i++) {
      if (score >= _ranks[i].threshold) rankIndex = i;
    }
    final rank = _ranks[rankIndex];
    final next = rankIndex < _ranks.length - 1 ? _ranks[rankIndex + 1] : null;
    final progress = next == null
        ? 1.0
        : (score - rank.threshold) / (next.threshold - rank.threshold);

    return InfoScaffold(
      title: 'Hall of Fame',
      icon: Icons.workspace_premium_rounded,
      // Landscape layout: rank panel on the left, records grid on the right.
      // Everything fits on one screen — no scrolling needed.
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: GlassPanel(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          colors: [Color(0xFFFFD84D), AppColors.goldDeep]),
                      boxShadow: [
                        BoxShadow(
                            color: Color(0x55E8890B),
                            blurRadius: 20,
                            offset: Offset(0, 6)),
                      ],
                    ),
                    child: const Icon(Icons.emoji_events_rounded,
                        color: Colors.white, size: 42),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                      begin: const Offset(1, 1),
                      end: const Offset(1.06, 1.06),
                      duration: 1400.ms),
                  const SizedBox(height: 10),
                  Text(rank.name,
                      style: AppText.display
                          .copyWith(fontSize: 26, color: AppColors.goldDeep)),
                  Text('Best score  $score',
                      style: AppText.body.copyWith(fontSize: 14)),
                  const SizedBox(height: 12),
                  ProgressRow(value: progress, color: AppColors.gold),
                  const SizedBox(height: 6),
                  Text(
                    next == null
                        ? 'Maximum rank reached!'
                        : '${next.threshold - score} points to ${next.name}',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.94, 0.94)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _record(Icons.timer_rounded, 'Longest Run', _time(s.bestTime), AppColors.cyan)),
                      const SizedBox(width: 12),
                      Expanded(child: _record(Icons.egg_rounded, 'Most Eggs (run)', '${s.bestRunEggs}', AppColors.green)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: _record(Icons.eco, 'Best Coins (run)', '${s.bestRunCoins}', AppColors.gold)),
                      const SizedBox(width: 12),
                      Expanded(child: _record(Icons.directions_run_rounded, 'Total Runs', '${s.totalRuns}', AppColors.purple)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _record(IconData icon, String label, String value, Color color) {
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  color: AppColors.ink)),
          Text(label,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(fontSize: 12)),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }
}
