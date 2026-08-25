import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/assets.dart';
import '../core/game_data.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'achievements_screen.dart';
import 'bestiary_screen.dart';
import 'collection_screen.dart';
import 'daily_bonus_dialog.dart';
import 'daily_tasks_screen.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'power_guide_screen.dart';
import 'records_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'statistics_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final store = GameStore.instance;
  final bank = AssetBank.instance;

  ChickenDef get chicken => kChickens[store.selectedChicken];

  @override
  void initState() {
    super.initState();
    // Show the daily welcome bonus once per calendar day, after the first
    // frame so the menu is already visible behind the dialog.
    if (store.canClaimStreak) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeShowDailyBonus();
      });
    }
  }

  Future<void> _maybeShowDailyBonus() async {
    if (!mounted || !store.canClaimStreak) return;
    final awarded = await DailyBonusDialog.show(context);
    if (awarded > 0 && mounted) setState(() {});
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, a, _) => page,
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
            child: child,
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Level background reused as the menu backdrop. cacheWidth keeps the
            // decoded bitmap small so we don't pressure memory on low-RAM phones.
            Image.asset(
              'assets/Plumepark_Sprint_gameplay_assets/bg_location3_asset.webp',
              fit: BoxFit.cover,
              cacheWidth: 1440,
              gaplessPlayback: true,
            ),
            // Scrim so glass panels and text stay readable over the scene.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x59000000), Color(0x8C0B2A16)],
                ),
              ),
            ),
            ..._blobs(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                child: Column(
                  children: [
                    _topBar(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 5, child: _hero()),
                          const SizedBox(width: 16),
                          Expanded(flex: 6, child: _menuColumn()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _quickAccess(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Soft decorative light spots that add depth without clutter.
  List<Widget> _blobs() {
    Widget blob(double size, Color color) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        );
    return [
      Positioned(top: -70, left: -50, child: blob(240, AppColors.gold.withValues(alpha: 0.20))),
      Positioned(bottom: -80, right: -40, child: blob(280, AppColors.green.withValues(alpha: 0.22))),
      Positioned(top: 40, right: 90, child: blob(150, AppColors.cyan.withValues(alpha: 0.12))),
    ];
  }

  Widget _topBar() {
    return Row(
      children: [
        GlassPanel(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded,
                  color: AppColors.gold, size: 20),
              const SizedBox(width: 8),
              Text('Best  ${store.highScore}',
                  style: const TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.ink,
                  )),
            ],
          ),
        ),
        const Spacer(),
        CoinBadge(amount: store.coins),
        const SizedBox(width: 10),
        CircleIconButton(
          icon: Icons.settings_rounded,
          onTap: () => _open(const SettingsScreen()),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.3, end: 0);
  }

  Widget _hero() {
    return GlassPanel(
      radius: 28,
      opacity: 0.5,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Image.asset(
            'assets/Plumepark_Sprint_additional_assets/Game_Name.webp',
            height: 74,
            fit: BoxFit.contain,
          ).animate().fadeIn(duration: 500.ms).scale(
              begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Spotlight glow behind the hen.
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.gold.withValues(alpha: 0.30),
                        AppColors.gold.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                // Soft grassy light pool the hen stands on.
                Align(
                  alignment: const Alignment(0, 0.9),
                  child: Container(
                    width: 150,
                    height: 30,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          AppColors.green.withValues(alpha: 0.38),
                          AppColors.green.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Zoom the hen out a touch so the whole body (incl. the round
                // bottom) always fits inside the panel with breathing room.
                FractionallySizedBox(
                  widthFactor: 0.82,
                  heightFactor: 0.78,
                  child: RawImage(
                    image: bank.chickens[chicken.portrait],
                    fit: BoxFit.contain,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(
                        begin: -6,
                        end: 6,
                        duration: 1400.ms,
                        curve: Curves.easeInOut),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(chicken.name, style: AppText.heading.copyWith(fontSize: 20)),
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    size: 13, color: AppColors.greenDeep),
                const SizedBox(width: 5),
                Text(chicken.ability,
                    style: AppText.body.copyWith(
                        fontSize: 12, color: AppColors.greenDeep)),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 450.ms).slideX(begin: -0.15, end: 0);
  }

  Widget _menuColumn() {
    return GlassPanel(
      radius: 28,
      opacity: 0.5,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Ready to run?', style: AppText.heading.copyWith(fontSize: 17)),
            const Spacer(),
            const Icon(Icons.egg_alt_rounded, color: AppColors.gold, size: 19),
          ],
        ),
        const SizedBox(height: 8),
        SquishButton(
          onTap: () => _open(const GameScreen()),
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_arrow_rounded, size: 28),
              SizedBox(width: 8),
              Text('PLAY',
                  style: TextStyle(
                      fontFamily: 'Baloo2',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ],
          ),
        ).animate().fadeIn(delay: 150.ms).slideX(begin: 0.3, end: 0),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _menuTile(Icons.pets_rounded, 'Chickens',
                  const [AppColors.green, AppColors.greenDeep],
                  () => _open(const ShopScreen(initialTab: 0))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _menuTile(Icons.upgrade_rounded, 'Upgrades',
                  const [AppColors.cyan, Color(0xFF1E88A8)],
                  () => _open(const ShopScreen(initialTab: 1))),
            ),
          ],
        ).animate().fadeIn(delay: 250.ms).slideX(begin: 0.3, end: 0),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _menuTile(Icons.map_rounded, 'Locations',
                  const [AppColors.purple, Color(0xFF6B45A0)],
                  () => _open(const ShopScreen(initialTab: 2))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _menuTile(Icons.task_alt_rounded, 'Daily Tasks',
                  const [AppColors.gold, AppColors.goldDeep],
                  () => _open(const DailyTasksScreen())),
            ),
          ],
        ).animate().fadeIn(delay: 350.ms).slideX(begin: 0.3, end: 0),
      ],
      ),
    ).animate().fadeIn(duration: 450.ms).slideX(begin: 0.15, end: 0);
  }

  Widget _menuTile(
      IconData icon, String label, List<Color> colors, VoidCallback onTap) {
    return SquishButton(
      onTap: onTap,
      colors: colors,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 7),
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                )),
          ),
        ],
      ),
    );
  }

  Widget _quickAccess() {
    final items = <(IconData, String, Widget)>[
      (Icons.emoji_events_rounded, 'Awards', const AchievementsScreen()),
      (Icons.bar_chart_rounded, 'Stats', const StatisticsScreen()),
      (Icons.workspace_premium_rounded, 'Fame', const RecordsScreen()),
      (Icons.egg_alt_rounded, 'Eggs', const CollectionScreen()),
      (Icons.bolt_rounded, 'Powers', const PowerGuideScreen()),
      (Icons.visibility_rounded, 'Foes', const BestiaryScreen()),
      (Icons.help_rounded, 'Help', const HowToPlayScreen()),
    ];
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final it = items[i];
          return _quickButton(it.$1, it.$2, () => _open(it.$3));
        },
      ),
    ).animate().fadeIn(delay: 450.ms);
  }

  Widget _quickButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            child: Icon(icon, color: AppColors.ink, size: 21),
          ),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)])),
        ],
      ),
    );
  }

}
