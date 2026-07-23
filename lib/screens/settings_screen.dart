import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'about_screen.dart';
import 'webview_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final store = GameStore.instance;

  @override
  Widget build(BuildContext context) {
    return InfoScaffold(
      title: 'Settings',
      icon: Icons.settings_rounded,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassPanel(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _toggle('Sound Effects', Icons.volume_up_rounded, store.soundOn, (v) {
                    setState(() => store.soundOn = v);
                    if (v) Audio.instance.play(Sfx.click);
                  }),
                  _divider(),
                  _toggle('Music', Icons.music_note_rounded, store.musicOn,
                      (v) => setState(() => store.musicOn = v)),
                  _divider(),
                  _toggle('Vibration', Icons.vibration_rounded, store.hapticsOn,
                      (v) => setState(() => store.hapticsOn = v)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassPanel(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _link('Privacy Policy', Icons.privacy_tip_rounded, () => _doc(
                      'Privacy Policy',
                      'https://plumeparksprint.com/privacy-policy.html',
                      'assets/web/privacy.html')),
                  _divider(),
                  _link('Support', Icons.support_agent_rounded, () => _doc(
                      'Support',
                      'https://plumeparksprint.com/support.html',
                      'assets/web/support.html')),
                  _divider(),
                  _link('About', Icons.info_rounded, () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const AboutScreen()));
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SquishButton(
              colors: const [AppColors.danger, Color(0xFFB23E1C)],
              padding: const EdgeInsets.symmetric(vertical: 16),
              onTap: _confirmReset,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_forever_rounded),
                  SizedBox(width: 8),
                  Text('Reset Progress'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text('Plumepark Sprint  •  v1.0.0',
                  style: AppText.body.copyWith(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  void _doc(String title, String url, String asset) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WebViewScreen(title: title, url: url, offlineAsset: asset),
    ));
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Reset Progress?',
            style: TextStyle(fontFamily: 'Baloo2', fontWeight: FontWeight.w700, color: AppColors.ink)),
        content: Text(
          'This permanently deletes coins, unlocks, upgrades, stats and records. This cannot be undone.',
          style: AppText.body.copyWith(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.resetProgress();
      if (mounted) setState(() {});
    }
  }

  Widget _divider() => Divider(height: 1, color: AppColors.inkSoft.withValues(alpha: 0.15));

  Widget _toggle(String label, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: AppColors.gold),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                    color: AppColors.ink)),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.green,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _link(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Audio.instance.play(Sfx.click, volume: 0.6);
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.green),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: 'Baloo2',
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                      color: AppColors.ink)),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
