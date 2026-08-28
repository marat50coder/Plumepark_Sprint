import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../yard/roster.dart';
import '../yard/honors.dart';
import '../yard/coop_book.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';

class LedgerHall extends StatelessWidget {
  const LedgerHall({super.key});

  String _time(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${sec}s';
    return '${sec}s';
  }

  @override
  Widget build(BuildContext context) {
    final s = CoopBook.shared;
    final unlockedAch = kAchievements.where(isAchievementUnlocked).length;
    final items = <(IconData, String, String, Color)>[
      (Icons.star_rounded, 'Best Score', '${s.highScore}', YardTint.gold),
      (Icons.timer_rounded, 'Best Survival', _time(s.bestTime), YardTint.cyan),
      (Icons.directions_run_rounded, 'Total Runs', '${s.totalRuns}', YardTint.green),
      (Icons.schedule_rounded, 'Time Played', _time(s.totalPlayTime), YardTint.purple),
      (Icons.egg_rounded, 'Eggs Collected', '${s.totalEggs}', YardTint.goldDeep),
      (Icons.diamond_rounded, 'Rare Eggs', '${s.rareEggs}', YardTint.cyan),
      (Icons.eco, 'Coins Earned', '${s.lifetimeCoins}', YardTint.gold),
      (Icons.bolt_rounded, 'Amplifiers Used', '${s.powerupsUsed}', YardTint.danger),
      (Icons.pets_rounded, 'Chickens', '${s.unlockedChickens.length}/${kChickens.length}', YardTint.green),
      (Icons.map_rounded, 'Locations', '${s.unlockedLocations.length}/${kLocations.length}', YardTint.purple),
      (Icons.emoji_events_rounded, 'Achievements', '$unlockedAch/${kAchievements.length}', YardTint.gold),
      (Icons.account_balance_wallet_rounded, 'Coins Balance', '${s.coins}', YardTint.goldDeep),
    ];

    return HallFrame(
      title: 'Statistics',
      icon: Icons.bar_chart_rounded,
      body: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 260,
          mainAxisExtent: 84,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final it = items[i];
          return FrostCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: it.$4.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(it.$1, color: it.$4, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: 'Baloo2',
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                              color: YardTint.ink)),
                      Text(it.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YardType.body.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (30 * i).ms).scale(begin: const Offset(0.92, 0.92));
        },
      ),
    );
  }
}
