import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../yard/sprites.dart';
import '../yard/roster.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';

class BasketHall extends StatelessWidget {
  const BasketHall({super.key});

  String _effect(EggEffect e) {
    switch (e) {
      case EggEffect.freeze:
        return 'Freezes pursuers briefly';
      case EggEffect.scoreX2:
        return 'Doubles score for a few seconds';
      case EggEffect.none:
        return 'Points & coins';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bank = SpriteCache.shared;
    return HallFrame(
      title: 'Egg Collection',
      icon: Icons.egg_alt_rounded,
      body: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          childAspectRatio: 0.78,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemCount: kEggs.length,
        itemBuilder: (context, i) {
          final egg = kEggs[i];
          return FrostCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Expanded(
                  child: RawImage(image: bank.eggs[egg.id]),
                ),
                const SizedBox(height: 6),
                Text(egg.name, style: YardType.heading.copyWith(fontSize: 16)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_rounded, size: 14, color: YardTint.gold),
                    const SizedBox(width: 3),
                    Text('${egg.points}',
                        style: YardType.body.copyWith(fontSize: 12)),
                    const SizedBox(width: 10),
                    const Icon(Icons.eco, size: 13, color: YardTint.goldDeep),
                    const SizedBox(width: 3),
                    Text('${egg.coins}',
                        style: YardType.body.copyWith(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(_effect(egg.effect),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: YardType.body.copyWith(fontSize: 11)),
              ],
            ),
          ).animate().fadeIn(delay: (40 * i).ms).scale(begin: const Offset(0.9, 0.9));
        },
      ),
    );
  }
}
