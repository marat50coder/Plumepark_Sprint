import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/theme.dart';
import '../core/widgets.dart';
import 'webview_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _doc(BuildContext c, String title, String url, String asset) {
    Navigator.of(c).push(MaterialPageRoute(
      builder: (_) => WebViewScreen(title: title, url: url, offlineAsset: asset),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return InfoScaffold(
      title: 'About',
      icon: Icons.info_rounded,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassPanel(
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
                    style: AppText.body.copyWith(fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Text('Plumepark Sprint  •  Version 1.0.0',
                      style: AppText.heading.copyWith(fontSize: 15)),
                  Text('Works fully offline',
                      style: AppText.body.copyWith(fontSize: 12)),
                ],
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SquishButton(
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
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SquishButton(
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
                            color: AppColors.ink,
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
