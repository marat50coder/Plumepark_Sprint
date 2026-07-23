import 'package:flutter/material.dart';
import 'theme.dart';

/// Playable chicken. [skin] is the top-down sprite used in gameplay,
/// [portrait] is the front-facing sprite used in menus.
class ChickenDef {
  final int id;
  final String name;
  final int portrait; // index in sprites/chickens
  final int skin; // index in sprites/chicken_skins
  final int price;
  final String ability;
  final double speedMul; // passive gameplay bonus
  final double magnetMul;
  const ChickenDef(this.id, this.name, this.portrait, this.skin, this.price,
      this.ability, this.speedMul, this.magnetMul);
}

const kChickens = <ChickenDef>[
  ChickenDef(0, 'Classic Hen', 0, 0, 0, 'Balanced all-rounder', 1.0, 1.0),
  ChickenDef(1, 'Golden Hen', 1, 3, 600, '+25% coins from eggs', 1.02, 1.05),
  ChickenDef(2, 'Shadow Hen', 2, 2, 900, 'Slightly faster sprint', 1.08, 1.0),
  ChickenDef(3, 'Fluffy Hen', 3, 4, 1400, 'Wider egg pickup radius', 1.0, 1.25),
  ChickenDef(4, 'Ninja Hen', 4, 8, 2200, 'Nimble & quick', 1.14, 1.05),
  ChickenDef(5, 'Frost Hen', 5, 22, 3200, 'Chill aura, big magnet', 1.05, 1.35),
  ChickenDef(6, 'Azure Hen', 6, 35, 4600, 'Fast & graceful', 1.16, 1.1),
];

/// Collectible egg types.
class EggDef {
  final int id;
  final String name;
  final int points;
  final int coins;
  final double weight; // spawn probability weight
  final EggEffect effect;
  const EggDef(
      this.id, this.name, this.points, this.coins, this.weight, this.effect);
}

enum EggEffect { none, freeze, scoreX2 }

const kEggs = <EggDef>[
  EggDef(0, 'Common', 1, 1, 60, EggEffect.none),
  EggDef(1, 'Golden', 3, 6, 16, EggEffect.none),
  EggDef(2, 'Frozen', 4, 3, 8, EggEffect.freeze),
  EggDef(3, 'Fire', 5, 4, 8, EggEffect.none),
  EggDef(4, 'Rainbow', 6, 5, 5, EggEffect.scoreX2),
  EggDef(5, 'Royal', 12, 15, 3, EggEffect.none),
];

/// Power-ups (amplifiers).
enum PowerType { turbo, fly, magnet, shield, doubleEgg }

class PowerDef {
  final PowerType type;
  final int sprite; // index in sprites/amplifiers
  final String name;
  final double duration;
  final Color color;
  const PowerDef(this.type, this.sprite, this.name, this.duration, this.color);
}

const kPowers = <PowerDef>[
  PowerDef(PowerType.turbo, 0, 'Turbo', 6, AppColors.gold),
  PowerDef(PowerType.fly, 1, 'Feather Dash', 5, AppColors.cyan),
  PowerDef(PowerType.magnet, 2, 'Magnet', 7, AppColors.danger),
  PowerDef(PowerType.shield, 3, 'Shield', 6, AppColors.cyan),
  PowerDef(PowerType.doubleEgg, 4, 'Double Eggs', 8, AppColors.green),
];

/// Pursuers. [sprite] index in sprites/enemies. [speed] px/sec base.
class EnemyDef {
  final int id;
  final String name;
  final int sprite;
  final double speed;
  final double radius;
  final int spawnAfter; // seconds of survival before this type appears
  const EnemyDef(
      this.id, this.name, this.sprite, this.speed, this.radius, this.spawnAfter);
}

// Base speeds are all kept below the hen's base speed (188). Distant pursuers
// rubber-band up to ~1.15x to stay in the chase, while [diffMul] adds a gentle
// late-game ramp — so the pack is always a threat but never outright unfair.
const kEnemies = <EnemyDef>[
  EnemyDef(0, 'Ranger', 0, 94, 30, 0),
  EnemyDef(1, 'Farmer', 1, 88, 32, 12),
  EnemyDef(2, 'Officer', 2, 108, 30, 26),
  EnemyDef(3, 'Guard Dog', 5, 134, 24, 42),
  EnemyDef(4, 'Cyclist', 3, 150, 28, 60),
  EnemyDef(5, 'St. Bernard', 7, 124, 30, 80),
  EnemyDef(6, 'Cart Patrol', 4, 144, 40, 100),
];

/// Locations (backgrounds).
class LocationDef {
  final int id;
  final String name;
  final String asset;
  final int price;
  const LocationDef(this.id, this.name, this.asset, this.price);
}

const kLocations = <LocationDef>[
  LocationDef(0, 'Bloom Gardens',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location1_asset.webp', 0),
  LocationDef(1, 'Rose Terrace',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location2_asset.webp', 800),
  LocationDef(2, 'Hedge Maze',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location3_asset.webp', 1200),
  LocationDef(3, 'Wild Meadow',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location4_asset.webp', 1800),
  LocationDef(4, 'Farm Fields',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location5_asset.webp', 2400),
  LocationDef(5, 'Sunset Grove',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location6_asset.webp', 3200),
  LocationDef(6, 'Misty Park',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location7_asset.webp', 4000),
  LocationDef(7, 'Autumn Trail',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location8_asset.webp', 5000),
  LocationDef(8, 'Crystal Pond',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location9_asset.webp', 6500),
  LocationDef(9, 'Royal Estate',
      'assets/Plumepark_Sprint_gameplay_assets/bg_location10_asset.webp', 8000),
];

/// Permanent upgrades.
class UpgradeDef {
  final String key;
  final String name;
  final String description;
  final int maxLevel;
  final int baseCost;
  final IconData icon;
  const UpgradeDef(this.key, this.name, this.description, this.maxLevel,
      this.baseCost, this.icon);

  int costFor(int currentLevel) => baseCost + baseCost * currentLevel;
}

const kUpgrades = <UpgradeDef>[
  UpgradeDef('speed', 'Sprint Speed', 'Move faster on every run', 5, 200,
      Icons.speed_rounded),
  UpgradeDef('magnet', 'Pickup Radius', 'Collect eggs from farther away', 5, 200,
      Icons.adjust_rounded),
  UpgradeDef('coin', 'Coin Boost', 'Earn more coins per egg', 5, 250,
      Icons.savings_rounded),
  UpgradeDef('power', 'Power Duration', 'Amplifiers last longer', 5, 250,
      Icons.bolt_rounded),
];
