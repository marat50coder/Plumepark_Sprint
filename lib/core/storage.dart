import 'package:shared_preferences/shared_preferences.dart';
import 'game_data.dart';

/// Lightweight persistent store for all game progression.
/// Fully offline (backed by SharedPreferences).
class GameStore {
  GameStore._();
  static final GameStore instance = GameStore._();

  late SharedPreferences _p;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    // Seed defaults on first launch.
    if (!_p.containsKey('coins')) _p.setInt('coins', 0);
    if (!_p.containsKey('unlockedChickens')) {
      _p.setStringList('unlockedChickens', ['0']);
    }
    if (!_p.containsKey('unlockedLocations')) {
      _p.setStringList('unlockedLocations', ['0']);
    }
  }

  // ---- Coins ----
  int get coins => _p.getInt('coins') ?? 0;
  set coins(int v) => _p.setInt('coins', v < 0 ? 0 : v);
  void addCoins(int v) => coins = coins + v;
  bool spend(int v) {
    if (coins < v) return false;
    coins = coins - v;
    return true;
  }

  // ---- Best score ----
  int get highScore => _p.getInt('highScore') ?? 0;
  set highScore(int v) => _p.setInt('highScore', v);

  int get totalEggs => _p.getInt('totalEggs') ?? 0;
  void addEggs(int v) => _p.setInt('totalEggs', totalEggs + v);

  // ---- Selection ----
  // Clamp to a valid index in case a previously-selected chicken was removed.
  int get selectedChicken =>
      (_p.getInt('selectedChicken') ?? 0).clamp(0, kChickens.length - 1);
  set selectedChicken(int v) => _p.setInt('selectedChicken', v);

  int get selectedLocation => _p.getInt('selectedLocation') ?? 0;
  set selectedLocation(int v) => _p.setInt('selectedLocation', v);

  // ---- Unlocks ----
  Set<int> get unlockedChickens =>
      (_p.getStringList('unlockedChickens') ?? ['0'])
          .map(int.parse)
          .where((id) => id >= 0 && id < kChickens.length)
          .toSet();
  void unlockChicken(int id) {
    final s = unlockedChickens..add(id);
    _p.setStringList('unlockedChickens', s.map((e) => '$e').toList());
  }

  Set<int> get unlockedLocations =>
      (_p.getStringList('unlockedLocations') ?? ['0'])
          .map(int.parse)
          .toSet();
  void unlockLocation(int id) {
    final s = unlockedLocations..add(id);
    _p.setStringList('unlockedLocations', s.map((e) => '$e').toList());
  }

  // ---- Upgrades (level 0..maxLevel) ----
  int upgradeLevel(String key) => _p.getInt('upg_$key') ?? 0;
  void setUpgradeLevel(String key, int level) => _p.setInt('upg_$key', level);

  // ---- Player profile ----
  //
  // Nickname and avatar are optional and purely cosmetic — every screen that
  // reads them tolerates an empty value and falls back to sensible defaults
  // (e.g. the selected chicken portrait for the avatar, "Player" for the nick).

  /// Player-chosen display name. Empty when never set.
  String get nickname => _p.getString('profile_nick') ?? '';

  /// Persists a trimmed nickname (empty string clears it).
  Future<void> setNickname(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _p.remove('profile_nick');
    } else {
      await _p.setString('profile_nick', trimmed);
    }
  }

  /// Absolute path to the current avatar image on disk. Empty when unset.
  String get avatarPath => _p.getString('profile_avatar') ?? '';

  /// Stores the avatar file path. Pass an empty string to clear it.
  Future<void> setAvatarPath(String path) async {
    if (path.isEmpty) {
      await _p.remove('profile_avatar');
    } else {
      await _p.setString('profile_avatar', path);
    }
  }

  // ---- Settings ----
  bool get soundOn => _p.getBool('soundOn') ?? true;
  set soundOn(bool v) => _p.setBool('soundOn', v);
  bool get musicOn => _p.getBool('musicOn') ?? true;
  set musicOn(bool v) => _p.setBool('musicOn', v);
  bool get hapticsOn => _p.getBool('hapticsOn') ?? true;
  set hapticsOn(bool v) => _p.setBool('hapticsOn', v);

  // ---- Lifetime statistics ----
  int get totalRuns => _p.getInt('stat_runs') ?? 0;
  int get totalPlayTime => _p.getInt('stat_playtime') ?? 0; // seconds
  int get lifetimeCoins => _p.getInt('stat_lifecoins') ?? 0;
  int get powerupsUsed => _p.getInt('stat_powerups') ?? 0;
  int get rareEggs => _p.getInt('stat_rare') ?? 0;
  int get bestTime => _p.getInt('stat_besttime') ?? 0; // best survival seconds
  int get bestRunEggs => _p.getInt('stat_runeggs') ?? 0;
  int get bestRunCoins => _p.getInt('stat_runcoins') ?? 0;

  /// Commits the results of a single run to lifetime + daily counters.
  void recordRun({
    required int timeSec,
    required int eggs,
    required int rare,
    required int coins,
    required int powerups,
  }) {
    ensureDaily();
    _p.setInt('stat_runs', totalRuns + 1);
    _p.setInt('stat_playtime', totalPlayTime + timeSec);
    _p.setInt('stat_lifecoins', lifetimeCoins + coins);
    _p.setInt('stat_powerups', powerupsUsed + powerups);
    _p.setInt('stat_rare', rareEggs + rare);
    if (timeSec > bestTime) _p.setInt('stat_besttime', timeSec);
    if (eggs > bestRunEggs) _p.setInt('stat_runeggs', eggs);
    if (coins > bestRunCoins) _p.setInt('stat_runcoins', coins);

    _p.setInt('d_eggs', dailyEggs + eggs);
    _p.setInt('d_coins', dailyCoins + coins);
    _p.setInt('d_powerups', dailyPowerups + powerups);
    _p.setInt('d_runs', dailyRuns + 1);
    _p.setInt('d_rare', dailyRare + rare);
    if (timeSec > dailyBestTime) _p.setInt('d_time', timeSec);
  }

  // ---- Daily tasks ----
  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// Resets daily counters when the calendar day changes.
  void ensureDaily() {
    if (_p.getString('daily_date') != _today) {
      _p.setString('daily_date', _today);
      _p.setInt('d_eggs', 0);
      _p.setInt('d_coins', 0);
      _p.setInt('d_powerups', 0);
      _p.setInt('d_runs', 0);
      _p.setInt('d_rare', 0);
      _p.setInt('d_time', 0);
      _p.setStringList('daily_claimed', <String>[]);
    }
  }

  /// Deterministic day seed so the active task set is stable within a day.
  int get daySeed {
    final n = DateTime.now();
    return n.year * 1000 + n.month * 40 + n.day;
  }

  int get dailyEggs => _p.getInt('d_eggs') ?? 0;
  int get dailyCoins => _p.getInt('d_coins') ?? 0;
  int get dailyPowerups => _p.getInt('d_powerups') ?? 0;
  int get dailyRuns => _p.getInt('d_runs') ?? 0;
  int get dailyRare => _p.getInt('d_rare') ?? 0;
  int get dailyBestTime => _p.getInt('d_time') ?? 0;

  int dailyMetric(String metric) {
    switch (metric) {
      case 'eggs':
        return dailyEggs;
      case 'coins':
        return dailyCoins;
      case 'powerups':
        return dailyPowerups;
      case 'runs':
        return dailyRuns;
      case 'rare':
        return dailyRare;
      case 'time':
        return dailyBestTime;
      default:
        return 0;
    }
  }

  Set<String> get claimedDaily =>
      (_p.getStringList('daily_claimed') ?? <String>[]).toSet();

  bool isDailyClaimed(String id) => claimedDaily.contains(id);

  void claimDaily(String id) {
    final s = claimedDaily..add(id);
    _p.setStringList('daily_claimed', s.toList());
  }

  // ---- Daily welcome-bonus streak ----
  //
  // The streak is a 7-day cycle. Coming back on consecutive calendar days
  // advances the pointer up to day 7 (bigger reward). Missing a day resets
  // the pointer to day 1. The pointer is persisted between claims — the
  // "current day" surfaced to the UI before claiming is `nextStreakDay`.

  /// Coin rewards for days 1..7 of the streak (index = day - 1).
  static const List<int> kStreakRewards = <int>[
    25, 40, 60, 90, 130, 180, 300,
  ];

  /// Length of the streak cycle. Kept as a getter so the UI stays in sync
  /// with the rewards list.
  int get streakCycleLength => kStreakRewards.length;

  /// Last claimed streak day (1..7). 0 means "never claimed".
  int get lastStreakDay => _p.getInt('streak_day') ?? 0;

  /// Calendar day of the last claim (YYYY-MM-DD). Empty when never claimed.
  String get lastStreakDate => _p.getString('streak_date') ?? '';

  /// True while today's welcome bonus has not been claimed yet.
  bool get canClaimStreak => lastStreakDate != _today;

  /// Day the player is currently on. Peek without mutating storage — the UI
  /// calls this to render "today" in the calendar before the tap on Claim.
  int get nextStreakDay {
    if (!canClaimStreak) return lastStreakDay;
    if (lastStreakDay == 0) return 1;
    final resumed = _isYesterday(lastStreakDate);
    if (!resumed) return 1;
    return (lastStreakDay % streakCycleLength) + 1;
  }

  /// Reward the player is about to receive if they claim right now.
  int get nextStreakReward => kStreakRewards[nextStreakDay - 1];

  /// Records the claim, awards coins and returns the amount granted.
  /// Returns 0 if the bonus was already claimed today (no-op).
  int claimStreak() {
    if (!canClaimStreak) return 0;
    final day = nextStreakDay;
    final reward = kStreakRewards[day - 1];
    _p.setInt('streak_day', day);
    _p.setString('streak_date', _today);
    addCoins(reward);
    return reward;
  }

  bool _isYesterday(String isoDate) {
    if (isoDate.isEmpty) return false;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final tag =
        '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';
    return isoDate == tag;
  }

  /// Wipes all progress and restores first-launch defaults. Audio/haptics
  /// preferences and the player profile (nickname + avatar) survive the wipe
  /// because they aren't progress — they're personal choices.
  Future<void> resetProgress() async {
    final sound = soundOn;
    final music = musicOn;
    final haptics = hapticsOn;
    final nick = nickname;
    final avatar = avatarPath;
    await _p.clear();
    _p.setInt('coins', 0);
    _p.setStringList('unlockedChickens', ['0']);
    _p.setStringList('unlockedLocations', ['0']);
    _p.setBool('soundOn', sound);
    _p.setBool('musicOn', music);
    _p.setBool('hapticsOn', haptics);
    if (nick.isNotEmpty) _p.setString('profile_nick', nick);
    if (avatar.isNotEmpty) _p.setString('profile_avatar', avatar);
  }
}
