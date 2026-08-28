import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../yard/tint.dart';
import '../yard/chips.dart';
import '../yard/honors.dart';
import '../folio/page.dart';

class AboutHall extends StatelessWidget {
  const AboutHall({super.key});

  void _doc(BuildContext c, String title, String url, String asset) {
    Navigator.of(c).push(MaterialPageRoute(
      builder: (_) => FolioPage(title: title, url: url, offlineAsset: asset),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return HallFrame(
      title: 'About',
      icon: Icons.info_rounded,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FrostCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Image.asset(
                    'assets/Plumepark_Sprint_additional_assets/Game_Name.webp',
                    height: 96,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A cozy top-down endless runner. Play as a runaway hen, '
                    'race across blooming gardens, scoop up eggs and coins, '
                    'trigger powerful amplifiers and outsmart a growing pack '
                    'of pursuers. Unlock chickens, locations and upgrades — '
                    'and chase your best score.',
                    textAlign: TextAlign.center,
                    style: YardType.body.copyWith(fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Text('Plumepark Sprint  •  Version $kShipMark',
                      style: YardType.heading.copyWith(fontSize: 15)),
                  Text('Works fully offline',
                      style: YardType.body.copyWith(fontSize: 12)),
                ],
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PressPill(
                    colors: const [Colors.white, Color(0xFFF0E8D6)],
                    onTap: () => _doc(
                      context,
                      'Privacy Policy',
                      'https://plumeparksprint.com/privacy-policy.html',
                      'assets/web/privacy.html',
                    ),
                    child: const Text('Privacy Policy',
                        style: TextStyle(
                            fontFamily: 'Baloo2',
                            color: YardTint.ink,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PressPill(
                    colors: const [Colors.white, Color(0xFFF0E8D6)],
                    onTap: () => _doc(
                      context,
                      'Support',
                      'https://plumeparksprint.com/support.html',
                      'assets/web/support.html',
                    ),
                    child: const Text('Support',
                        style: TextStyle(
                            fontFamily: 'Baloo2',
                            color: YardTint.ink,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
