import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../yard/sprites.dart';
import '../yard/roster.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';

class FoeHall extends StatelessWidget {
  const FoeHall({super.key});

  String _threat(double speed) {
    if (speed >= 140) return 'Extreme';
    if (speed >= 120) return 'High';
    if (speed >= 100) return 'Medium';
    return 'Low';
  }

  Color _threatColor(double speed) {
    if (speed >= 140) return YardTint.danger;
    if (speed >= 120) return YardTint.goldDeep;
    if (speed >= 100) return YardTint.gold;
    return YardTint.green;
  }

  @override
  Widget build(BuildContext context) {
    final bank = SpriteCache.shared;
    return HallFrame(
      title: 'Bestiary',
      icon: Icons.visibility_rounded,
      body: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 300,
          childAspectRatio: 2.4,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: kEnemies.length,
        itemBuilder: (context, i) {
          final e = kEnemies[i];
          return FrostCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: RawImage(image: bank.enemies[e.sprite]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(e.name, style: YardType.heading.copyWith(fontSize: 16)),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              size: 14, color: _threatColor(e.speed)),
                          const SizedBox(width: 3),
                          Text('Threat: ${_threat(e.speed)}',
                              style: YardType.body.copyWith(
                                  fontSize: 12, color: _threatColor(e.speed))),
                        ],
                      ),
                      Text(
                          e.spawnAfter == 0
                              ? 'Appears from the start'
                              : 'Appears after ${e.spawnAfter}s',
                          style: YardType.body.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (40 * i).ms).slideY(begin: 0.1, end: 0);
        },
      ),
    );
  }
}
