import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/assets.dart';
import '../core/game_data.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class PowerGuideScreen extends StatelessWidget {
  const PowerGuideScreen({super.key});

  String _desc(PowerType t) {
    switch (t) {
      case PowerType.turbo:
        return 'Sprint dramatically faster to outrun everything.';
      case PowerType.fly:
        return 'Dash on feathers — invincible and extra fast.';
      case PowerType.magnet:
        return 'Pull nearby eggs and coins straight to you.';
      case PowerType.shield:
        return 'A protective bubble — pursuers cannot catch you.';
      case PowerType.doubleEgg:
        return 'Every egg is worth double points.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bank = AssetBank.instance;
    return InfoScaffold(
      title: 'Amplifiers',
      icon: Icons.bolt_rounded,
      body: ListView.separated(
        itemCount: kPowers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final p = kPowers[i];
          return GlassPanel(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: p.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: RawImage(image: bank.powers[p.sprite]),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(p.name, style: AppText.heading.copyWith(fontSize: 18)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: p.color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('${p.duration.toInt()}s',
                                style: TextStyle(
                                    fontFamily: 'Baloo2',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: p.color)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(_desc(p.type), style: AppText.body.copyWith(fontSize: 13, height: 1.3)),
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
