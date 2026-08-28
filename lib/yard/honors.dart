import 'package:flutter/material.dart';
import 'coop_book.dart';

const kShipMark = '1.0.2';

/// ---------------- Achievements ----------------
class AchievementDef {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final String metric; // key resolved by [metricValue]
  final int target;
  const AchievementDef(
      this.id, this.title, this.description, this.icon, this.metric, this.target);
}

int metricValue(String metric) {
  final s = CoopBook.shared;
  switch (metric) {
    case 'runs':
      return s.totalRuns;
    case 'eggs':
      return s.totalEggs;
    case 'lifecoins':
      return s.lifetimeCoins;
    case 'besttime':
      return s.bestTime;
    case 'score':
      return s.highScore;
    case 'powerups':
      return s.powerupsUsed;
    case 'rare':
      return s.rareEggs;
    case 'chickens':
      return s.unlockedChickens.length;
    case 'locations':
      return s.unlockedLocations.length;
    default:
      return 0;
  }
}

const kAchievements = <AchievementDef>[
  AchievementDef('first_run', 'First Steps', 'Finish your first run',
      Icons.flag_rounded, 'runs', 1),
  AchievementDef('runs_10', 'Regular', 'Play 10 runs',
      Icons.directions_run_rounded, 'runs', 10),
  AchievementDef('runs_50', 'Dedicated', 'Play 50 runs',
      Icons.military_tech_rounded, 'runs', 50),
  AchievementDef('eggs_50', 'Egg Rookie', 'Collect 50 eggs total',
      Icons.egg_rounded, 'eggs', 50),
  AchievementDef('eggs_500', 'Egg Master', 'Collect 500 eggs total',
      Icons.egg_alt_rounded, 'eggs', 500),
  AchievementDef('eggs_2000', 'Egg Legend', 'Collect 2000 eggs total',
      Icons.workspace_premium_rounded, 'eggs', 2000),
  AchievementDef('rare_25', 'Treasure Hunter', 'Collect 25 rare eggs',
      Icons.diamond_rounded, 'rare', 25),
  AchievementDef('coins_1k', 'Coin Saver', 'Earn 1,000 coins in total',
      Icons.savings_rounded, 'lifecoins', 1000),
  AchievementDef('coins_10k', 'Wealthy', 'Earn 10,000 coins in total',
      Icons.account_balance_rounded, 'lifecoins', 10000),
  AchievementDef('time_60', 'Survivor', 'Survive 60s in a single run',
      Icons.timer_rounded, 'besttime', 60),
  AchievementDef('time_180', 'Marathoner', 'Survive 180s in a single run',
      Icons.timelapse_rounded, 'besttime', 180),
  AchievementDef('score_100', 'Scorer', 'Reach a score of 100',
      Icons.star_rounded, 'score', 100),
  AchievementDef('score_500', 'High Scorer', 'Reach a score of 500',
      Icons.stars_rounded, 'score', 500),
  AchievementDef('powers_25', 'Power User', 'Use 25 amplifiers',
      Icons.bolt_rounded, 'powerups', 25),
  AchievementDef('chickens_3', 'Collector', 'Unlock 3 chickens',
      Icons.pets_rounded, 'chickens', 3),
  AchievementDef('chickens_all', 'Full Coop', 'Unlock every chicken',
      Icons.emoji_events_rounded, 'chickens', 8),
  AchievementDef('loc_3', 'Explorer', 'Unlock 3 locations',
      Icons.map_rounded, 'locations', 3),
  AchievementDef('loc_all', 'Globetrotter', 'Unlock every location',
      Icons.public_rounded, 'locations', 10),
];

bool isAchievementUnlocked(AchievementDef a) => metricValue(a.metric) >= a.target;

/// ---------------- Daily tasks ----------------
class DailyTaskDef {
  final String id;
  final String metric; // eggs / coins / powerups / runs / rare / time
  final int target;
  final int reward;
  final String label;
  final IconData icon;
  const DailyTaskDef(
      this.id, this.metric, this.target, this.reward, this.label, this.icon);
}

const _dailyPool = <DailyTaskDef>[
  DailyTaskDef('d_eggs_40', 'eggs', 40, 120, 'Collect 40 eggs', Icons.egg_rounded),
  DailyTaskDef('d_eggs_80', 'eggs', 80, 220, 'Collect 80 eggs', Icons.egg_alt_rounded),
  DailyTaskDef('d_coins_150', 'coins', 150, 150, 'Earn 150 coins', Icons.eco),
  DailyTaskDef('d_runs_3', 'runs', 3, 120, 'Play 3 runs', Icons.directions_run_rounded),
  DailyTaskDef('d_runs_5', 'runs', 5, 200, 'Play 5 runs', Icons.replay_rounded),
  DailyTaskDef('d_power_5', 'powerups', 5, 160, 'Use 5 amplifiers', Icons.bolt_rounded),
  DailyTaskDef('d_rare_5', 'rare', 5, 180, 'Collect 5 rare eggs', Icons.diamond_rounded),
  DailyTaskDef('d_time_90', 'time', 90, 200, 'Survive 90 seconds', Icons.timer_rounded),
];

/// Returns today's 3 active tasks, chosen deterministically from the day seed.
List<DailyTaskDef> activeDailyTasks() {
  final seed = CoopBook.shared.daySeed;
  final pool = List<DailyTaskDef>.from(_dailyPool);
  final order = List<int>.generate(pool.length, (i) => i);
  var cursor = seed;
  var tail = order.length - 1;
  while (tail > 0) {
    cursor = (cursor * 1103515245 + 12345) & 0x7fffffff;
    final pick = cursor % (tail + 1);
    final swap = order[tail];
    order[tail] = order[pick];
    order[pick] = swap;
    tail--;
  }
  return <DailyTaskDef>[pool[order[0]], pool[order[1]], pool[order[2]]];
}
