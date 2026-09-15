import 'package:flutter/material.dart';

import '../yard/chirps.dart';
import '../yard/coop_book.dart';
import '../yard/honors.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';
import 'about.dart';
import '../folio/page.dart';

class NestDesk extends StatefulWidget {
  const NestDesk({super.key});

  @override
  State<NestDesk> createState() => _NestDeskState();
}

class _NestDeskState extends State<NestDesk> {
  final store = CoopBook.shared;

  @override
  Widget build(BuildContext context) {
    return HallFrame(
      title: 'Settings',
      icon: Icons.settings_rounded,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _profileCard(),
            const SizedBox(height: 14),
            FrostCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _toggle('Sound Effects', Icons.volume_up_rounded, store.soundOn, (v) {
                    setState(() => store.soundOn = v);
                    if (v) Chirps.shared.play(Chirp.click);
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
            FrostCard(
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
                        builder: (_) => const AboutHall()));
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PressPill(
              colors: const [YardTint.danger, Color(0xFFB23E1C)],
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
              child: Text('Plumepark Sprint  •  v$kShipMark',
                  style: YardType.body.copyWith(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Profile card (avatar + nickname).
  // ────────────────────────────────────────────────────────────────

  Widget _profileCard() {
    final nick = store.nickname.isEmpty ? 'Player' : store.nickname;

    return FrostCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFE38A), YardTint.goldDeep],
              ),
              boxShadow: const [
                BoxShadow(
                    color: YardTint.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 6)),
              ],
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.5),
            ),
            child: const Center(
              child: Icon(Icons.person_rounded, size: 40, color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_rounded,
                        size: 16, color: YardTint.gold),
                    const SizedBox(width: 6),
                    Text('Profile',
                        style: YardType.body.copyWith(
                          fontSize: 12,
                          color: YardTint.inkSoft,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  nick,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: YardTint.ink,
                  ),
                ),
                const SizedBox(height: 6),
                _chipButton(
                  icon: Icons.edit_rounded,
                  label: 'Edit name',
                  onTap: _editNickname,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Chirps.shared.play(Chirp.click, volume: 0.6);
        onTap();
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: YardTint.green.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: YardTint.greenDeep.withValues(alpha: 0.35), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: YardTint.greenDeep),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: YardTint.greenDeep,
                )),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Nickname editor.
  // ────────────────────────────────────────────────────────────────

  Future<void> _editNickname() async {
    final controller = TextEditingController(text: store.nickname);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YardTint.cream,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Your name',
            style: TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w700,
              color: YardTint.ink,
            )),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 18,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: YardTint.ink),
          decoration: InputDecoration(
            hintText: 'Player',
            hintStyle: const TextStyle(color: YardTint.inkSoft),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(
                    color: YardTint.inkSoft, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save',
                style: TextStyle(
                    color: YardTint.greenDeep, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (result == null) return;
    await store.setNickname(result);
    if (mounted) setState(() {});
  }

  // ────────────────────────────────────────────────────────────────
  // Existing settings helpers.
  // ────────────────────────────────────────────────────────────────

  void _doc(String title, String url, String asset) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FolioPage(title: title, url: url, offlineAsset: asset),
    ));
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YardTint.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Reset Progress?',
            style: TextStyle(fontFamily: 'Baloo2', fontWeight: FontWeight.w700, color: YardTint.ink)),
        content: Text(
          'This permanently deletes coins, unlocks, upgrades, stats and records. This cannot be undone.',
          style: YardType.body.copyWith(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: YardTint.inkSoft, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: YardTint.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.resetProgress();
      if (mounted) setState(() {});
    }
  }

  Widget _divider() => Divider(height: 1, color: YardTint.inkSoft.withValues(alpha: 0.15));

  Widget _toggle(String label, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: YardTint.gold),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                    color: YardTint.ink)),
          ),
          Switch(
            value: value,
            activeThumbColor: YardTint.green,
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
        Chirps.shared.play(Chirp.click, volume: 0.6);
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: YardTint.green),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: 'Baloo2',
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                      color: YardTint.ink)),
            ),
            const Icon(Icons.chevron_right_rounded, color: YardTint.inkSoft),
          ],
        ),
      ),
    );
  }
}
