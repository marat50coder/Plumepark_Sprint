import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final steps = <(IconData, String, String, Color)>[
      (Icons.touch_app_rounded, 'Move', 'Drag anywhere on screen. A joystick appears under your finger and your hen sprints in that direction.', AppColors.green),
      (Icons.egg_rounded, 'Collect eggs', 'Grab common and rare eggs for points and coins. Rare eggs are worth much more.', AppColors.gold),
      (Icons.eco, 'Grab coins', 'Coins are spent in the shop to unlock chickens, locations and upgrades.', AppColors.goldDeep),
      (Icons.bolt_rounded, 'Use amplifiers', 'Turbo, Magnet, Shield, Feather Dash and Double Eggs give you a temporary edge.', AppColors.cyan),
      (Icons.directions_run_rounded, 'Dodge pursuers', 'Rangers, dogs and more chase you. Getting caught ends the run — keep moving!', AppColors.danger),
      (Icons.trending_up_rounded, 'Survive & grow', 'Danger rises over time. Push for a higher score and complete daily tasks.', AppColors.purple),
    ];

    return InfoScaffold(
      title: 'How to Play',
      icon: Icons.help_rounded,
      body: ListView.separated(
        itemCount: steps.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final st = steps[i];
          return GlassPanel(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: st.$4.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(st.$1, color: st.$4, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${st.$2}',
                          style: AppText.heading.copyWith(fontSize: 17)),
                      const SizedBox(height: 4),
                      Text(st.$3, style: AppText.body.copyWith(fontSize: 13, height: 1.35)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.08, end: 0);
        },
      ),
    );
  }
}
