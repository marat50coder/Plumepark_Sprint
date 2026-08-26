import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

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
  final ImagePicker _picker = ImagePicker();

  // Bumped every time the avatar file changes so FileImage evicts its cache
  // and picks up the new bitmap even though the path may stay the same.
  int _avatarRev = 0;

  bool _busyAvatar = false;

  @override
  Widget build(BuildContext context) {
    return InfoScaffold(
      title: 'Settings',
      icon: Icons.settings_rounded,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _profileCard(),
            const SizedBox(height: 14),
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

  // ────────────────────────────────────────────────────────────────
  // Profile card (avatar + nickname).
  // ────────────────────────────────────────────────────────────────

  Widget _profileCard() {
    final hasAvatar = store.avatarPath.isNotEmpty &&
        File(store.avatarPath).existsSync();
    final nick = store.nickname.isEmpty ? 'Player' : store.nickname;

    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          _avatarCircle(hasAvatar: hasAvatar),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_rounded,
                        size: 16, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Text('Profile',
                        style: AppText.body.copyWith(
                          fontSize: 12,
                          color: AppColors.inkSoft,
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
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chipButton(
                      icon: Icons.edit_rounded,
                      label: 'Edit name',
                      onTap: _editNickname,
                    ),
                    _chipButton(
                      icon: Icons.photo_camera_rounded,
                      label: hasAvatar ? 'Change photo' : 'Add photo',
                      onTap: _pickAvatarSource,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarCircle({required bool hasAvatar}) {
    return GestureDetector(
      onTap: _busyAvatar ? null : _pickAvatarSource,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFE38A), AppColors.goldDeep],
              ),
              boxShadow: const [
                BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 6)),
              ],
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.5),
            ),
            child: ClipOval(
              child: hasAvatar
                  ? Image(
                      key: ValueKey('avatar-$_avatarRev'),
                      image: FileImage(File(store.avatarPath)),
                      fit: BoxFit.cover,
                      width: 76,
                      height: 76,
                      gaplessPlayback: true,
                    )
                  : const Center(
                      child: Icon(Icons.person_rounded,
                          size: 40, color: Colors.white),
                    ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.9), width: 2),
              ),
              child: _busyAvatar
                  ? const Padding(
                      padding: EdgeInsets.all(5),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Icon(Icons.photo_camera_rounded,
                      size: 14, color: Colors.white),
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
        Audio.instance.play(Sfx.click, volume: 0.6);
        onTap();
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.green.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: AppColors.greenDeep.withValues(alpha: 0.35), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.greenDeep),
            const SizedBox(width: 5),
            Text(label,
                style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.greenDeep,
                )),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Avatar flow.
  // ────────────────────────────────────────────────────────────────

  Future<void> _pickAvatarSource() async {
    if (_busyAvatar) return;
    final hasAvatar = store.avatarPath.isNotEmpty &&
        File(store.avatarPath).existsSync();

    final choice = await showModalBottomSheet<_AvatarAction>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AvatarSheet(canRemove: hasAvatar),
    );
    if (choice == null) return;

    switch (choice) {
      case _AvatarAction.camera:
        await _pickAndSave(ImageSource.camera);
      case _AvatarAction.gallery:
        await _pickAndSave(ImageSource.gallery);
      case _AvatarAction.remove:
        await _removeAvatar();
    }
  }

  Future<void> _pickAndSave(ImageSource source) async {
    setState(() => _busyAvatar = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 88,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop your photo',
            toolbarColor: const Color(0xFFF5A623),
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            aspectRatioPresets: [CropAspectRatioPreset.square],
            lockAspectRatio: true,
            hideBottomControls: true,
          ),
          IOSUiSettings(
            title: 'Crop your photo',
            aspectRatioPresets: [CropAspectRatioPreset.square],
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            rotateButtonsHidden: false,
          ),
        ],
      );
      if (cropped == null) return;

      final savedPath = await _persistToProfileDir(File(cropped.path));
      await store.setAvatarPath(savedPath);
      if (!mounted) return;
      setState(() => _avatarRev++);
    } on PlatformException catch (e) {
      _snack('Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}: ${e.message ?? e.code}');
    } catch (e) {
      _snack('Something went wrong while updating the avatar.');
    } finally {
      if (mounted) setState(() => _busyAvatar = false);
    }
  }

  Future<void> _removeAvatar() async {
    final path = store.avatarPath;
    await store.setAvatarPath('');
    if (path.isNotEmpty) {
      final f = File(path);
      if (await f.exists()) {
        try { await f.delete(); } catch (_) {}
      }
    }
    if (!mounted) return;
    setState(() => _avatarRev++);
  }

  /// Copies the cropped image into `<docs>/profile/avatar_<epoch>.jpg` so it
  /// survives when the temp file from image_picker is cleaned up. A fresh
  /// filename per save also side-steps any lingering platform image cache.
  Future<String> _persistToProfileDir(File source) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/profile');
    if (!await dir.exists()) await dir.create(recursive: true);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final dest = File('${dir.path}/avatar_$ts.jpg');
    await source.copy(dest.path);
    // Clean up older avatar files so profile/ doesn't accumulate junk.
    try {
      final entries = dir.listSync();
      for (final e in entries) {
        if (e is File && e.path != dest.path) {
          try { await e.delete(); } catch (_) {}
        }
      }
    } catch (_) {}
    return dest.path;
  }

  // ────────────────────────────────────────────────────────────────
  // Nickname editor.
  // ────────────────────────────────────────────────────────────────

  Future<void> _editNickname() async {
    final controller = TextEditingController(text: store.nickname);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cream,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Your name',
            style: TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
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
              color: AppColors.ink),
          decoration: InputDecoration(
            hintText: 'Player',
            hintStyle: const TextStyle(color: AppColors.inkSoft),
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
                    color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save',
                style: TextStyle(
                    color: AppColors.greenDeep, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (result == null) return;
    await store.setNickname(result);
    if (mounted) setState(() {});
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: const TextStyle(
                fontFamily: 'Baloo2', fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Existing settings helpers.
  // ────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────
// Avatar source picker (bottom sheet).
// ─────────────────────────────────────────────────────────────────

enum _AvatarAction { camera, gallery, remove }

class _AvatarSheet extends StatelessWidget {
  final bool canRemove;
  const _AvatarSheet({required this.canRemove});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        child: GlassPanel(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.inkSoft.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text('Profile photo',
                  style: AppText.heading.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _row(context, Icons.photo_camera_rounded, 'Take a photo',
                  _AvatarAction.camera),
              _row(context, Icons.photo_library_rounded, 'Choose from gallery',
                  _AvatarAction.gallery),
              if (canRemove)
                _row(context, Icons.delete_outline_rounded, 'Remove current',
                    _AvatarAction.remove,
                    color: AppColors.danger),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel',
                    style: TextStyle(
                        fontFamily: 'Baloo2',
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label,
      _AvatarAction action,
      {Color color = AppColors.ink}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pop(context, action),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: color,
                  )),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
