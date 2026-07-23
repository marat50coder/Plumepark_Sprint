import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/meta.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final unlocked = kAchievements.where(isAchievementUnlocked).length;
    return InfoScaffold(
      title: 'Achievements',
      icon: Icons.emoji_events_rounded,
      trailing: GlassPanel(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text('$unlocked / ${kAchievements.length}',
            style: const TextStyle(
                fontFamily: 'Baloo2',
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                fontSize: 16)),
      ),
      body: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 380,
          mainAxisExtent: 108,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: kAchievements.length,
        itemBuilder: (context, i) {
          final a = kAchievements[i];
          final done = isAchievementUnlocked(a);
          final current = metricValue(a.metric).clamp(0, a.target);
          return GlassPanel(
            padding: const EdgeInsets.all(12),
            opacity: done ? 0.85 : 0.62,
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: done
                          ? const [AppColors.gold, AppColors.goldDeep]
                          : [AppColors.inkSoft.withValues(alpha: 0.4),
                              AppColors.inkSoft.withValues(alpha: 0.25)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(done ? a.icon : Icons.lock_rounded,
                      color: Colors.white, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading.copyWith(fontSize: 16)),
                      Text(a.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(fontSize: 12)),
                      const SizedBox(height: 6),
                      ProgressRow(
                        value: current / a.target,
                        color: done ? AppColors.gold : AppColors.green,
                      ),
                      const SizedBox(height: 2),
                      Text('$current / ${a.target}',
                          style: AppText.body.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (30 * i).ms).slideY(begin: 0.1, end: 0);
        },
      ),
    );
  }
}
