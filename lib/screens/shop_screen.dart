import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class ShopScreen extends StatefulWidget {
  final int initialTab;
  const ShopScreen({super.key, this.initialTab = 0});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final store = GameStore.instance;
  final bank = AssetBank.instance;
  late int _tab = widget.initialTab;

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        content: Text(msg,
            style: const TextStyle(fontFamily: 'Quicksand', fontWeight: FontWeight.w700)),
        duration: const Duration(milliseconds: 1200),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kAppBackground),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    _segment(),
                    const Spacer(),
                    CoinBadge(amount: store.coins),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(child: _body()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _segment() {
    const labels = ['Chickens', 'Upgrades', 'Locations'];
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (i) {
          final active = _tab == i;
          return GestureDetector(
            onTap: () {
              Audio.instance.play(Sfx.click, volume: 0.6);
              setState(() => _tab = i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppColors.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(labels[i],
                  style: TextStyle(
                    fontFamily: 'Baloo2',
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: active ? Colors.white : AppColors.inkSoft,
                  )),
            ),
          );
        }),
      ),
    );
  }

  Widget _body() {
    switch (_tab) {
      case 1:
        return _upgrades();
      case 2:
        return _locations();
      default:
        return _chickens();
    }
  }

  // ---------------- Chickens ----------------
  Widget _chickens() {
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        childAspectRatio: 0.82,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: kChickens.length,
      itemBuilder: (context, i) {
        final c = kChickens[i];
        final owned = store.unlockedChickens.contains(c.id);
        final selected = store.selectedChicken == c.id;
        return GlassPanel(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(
                child: RawImage(
                  image: bank.chickens[c.portrait],
                  fit: BoxFit.contain,
                ),
              ),
              Text(c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading.copyWith(fontSize: 15)),
              const SizedBox(height: 6),
              _actionButton(
                owned: owned,
                selected: selected,
                price: c.price,
                onSelect: () {
                  setState(() => store.selectedChicken = c.id);
                  Audio.instance.play(Sfx.click);
                },
                onBuy: () {
                  if (store.spend(c.price)) {
                    store.unlockChicken(c.id);
                    store.selectedChicken = c.id;
                    Audio.instance.play(Sfx.unlockChicken);
                    setState(() {});
                  } else {
                    _toast('Not enough coins');
                  }
                },
              ),
            ],
          ),
        ).animate().fadeIn(delay: (40 * i).ms).scale(begin: const Offset(0.9, 0.9));
      },
    );
  }

  // ---------------- Locations ----------------
  Widget _locations() {
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 320,
        childAspectRatio: 1.28,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: kLocations.length,
      itemBuilder: (context, i) {
        final loc = kLocations[i];
        final owned = store.unlockedLocations.contains(loc.id);
        final selected = store.selectedLocation == loc.id;
        return GlassPanel(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Thumbnails are small; decode downsized to avoid loading
                      // ten full-resolution backgrounds into memory at once.
                      Image.asset(loc.asset, fit: BoxFit.cover, cacheWidth: 480),
                      if (!owned)
                        Container(
                          color: Colors.black.withValues(alpha: 0.35),
                          child: const Center(
                            child: Icon(Icons.lock_rounded,
                                color: Colors.white, size: 30),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(loc.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.heading.copyWith(fontSize: 15)),
                  ),
                  _actionButton(
                    owned: owned,
                    selected: selected,
                    price: loc.price,
                    compact: true,
                    onSelect: () {
                      setState(() => store.selectedLocation = loc.id);
                      Audio.instance.play(Sfx.click);
                    },
                    onBuy: () {
                      if (store.spend(loc.price)) {
                        store.unlockLocation(loc.id);
                        store.selectedLocation = loc.id;
                        Audio.instance.play(Sfx.unlockLocation);
                        setState(() {});
                      } else {
                        _toast('Not enough coins');
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(delay: (40 * i).ms);
      },
    );
  }

  // ---------------- Upgrades ----------------
  Widget _upgrades() {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: kUpgrades.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final u = kUpgrades[i];
        final level = store.upgradeLevel(u.key);
        final maxed = level >= u.maxLevel;
        final cost = u.costFor(level);
        return GlassPanel(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.cyan, Color(0xFF1E88A8)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(u.icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name, style: AppText.heading.copyWith(fontSize: 17)),
                    Text(u.description,
                        style: AppText.body.copyWith(fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(u.maxLevel, (l) {
                        final filled = l < level;
                        return Container(
                          margin: const EdgeInsets.only(right: 5),
                          width: 22,
                          height: 8,
                          decoration: BoxDecoration(
                            color: filled
                                ? AppColors.green
                                : AppColors.inkSoft.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              maxed
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('MAX',
                          style: TextStyle(
                              fontFamily: 'Baloo2',
                              fontWeight: FontWeight.w700,
                              color: AppColors.green,
                              fontSize: 16)),
                    )
                  : SquishButton(
                      colors: const [AppColors.green, AppColors.greenDeep],
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      onTap: () {
                        if (store.spend(cost)) {
                          store.setUpgradeLevel(u.key, level + 1);
                          Audio.instance.play(Sfx.mission);
                          setState(() {});
                        } else {
                          _toast('Not enough coins');
                        }
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.eco, size: 16, color: Colors.white),
                          const SizedBox(width: 6),
                          Text('$cost',
                              style: const TextStyle(
                                  fontFamily: 'Baloo2',
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  fontSize: 16)),
                        ],
                      ),
                    ),
            ],
          ),
        ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.1, end: 0);
      },
    );
  }

  Widget _actionButton({
    required bool owned,
    required bool selected,
    required int price,
    required VoidCallback onSelect,
    required VoidCallback onBuy,
    bool compact = false,
  }) {
    if (selected) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.green.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text('Selected',
            style: TextStyle(
                fontFamily: 'Baloo2',
                fontWeight: FontWeight.w700,
                color: AppColors.greenDeep,
                fontSize: 14)),
      );
    }
    if (owned) {
      return SquishButton(
        colors: const [AppColors.green, AppColors.greenDeep],
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18, vertical: 10),
        onTap: onSelect,
        child: const Text('Select',
            style: TextStyle(
                fontFamily: 'Baloo2',
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontSize: 14)),
      );
    }
    return SquishButton(
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16, vertical: 10),
      onTap: onBuy,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text('$price',
              style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontSize: 14)),
        ],
      ),
    );
  }
}
