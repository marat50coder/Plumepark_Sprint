import 'package:shared_preferences/shared_preferences.dart';
import 'game_data.dart';

const String _ns = 'cps.hen.';

/// Lightweight persistent store for all game progression.
/// Fully offline (backed by SharedPreferences).
class GameStore {
  GameStore._();
  static final GameStore instance = GameStore._();

  late SharedPreferences _p;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    // Seed defaults on first launch.
    if (!_p.containsKey('${_ns}seed')) _p.setInt('${_ns}seed', 0);
    if (!_p.containsKey('${_ns}hens.open')) {
      _p.setStringList('${_ns}hens.open', ['0']);
    }
    if (!_p.containsKey('${_ns}plots.open')) {
      _p.setStringList('${_ns}plots.open', ['0']);
    }
  }

  // ---- Coins ----
  int get coins => _p.getInt('${_ns}seed') ?? 0;
  set coins(int v) => _p.setInt('${_ns}seed', v < 0 ? 0 : v);
  void addCoins(int v) => coins = coins + v;
  bool spend(int v) {
    if (coins < v) return false;
    coins = coins - v;
    return true;
  }

  // ---- Best score ----
  int get highScore => _p.getInt('${_ns}peak') ?? 0;
  set highScore(int v) => _p.setInt('${_ns}peak', v);

  int get totalEggs => _p.getInt('${_ns}yolks') ?? 0;
  void addEggs(int v) => _p.setInt('${_ns}yolks', totalEggs + v);

  // ---- Selection ----
  // Clamp to a valid index in case a previously-selected chicken was removed.
  int get selectedChicken =>
      (_p.getInt('${_ns}hen') ?? 0).clamp(0, kChickens.length - 1);
  set selectedChicken(int v) => _p.setInt('${_ns}hen', v);

  int get selectedLocation => _p.getInt('${_ns}plot') ?? 0;
  set selectedLocation(int v) => _p.setInt('${_ns}plot', v);

  // ---- Unlocks ----
  Set<int> get unlockedChickens =>
      (_p.getStringList('${_ns}hens.open') ?? ['0'])
          .map(int.parse)
          .where((id) => id >= 0 && id < kChickens.length)
          .toSet();
  void unlockChicken(int id) {
    final s = unlockedChickens..add(id);
    _p.setStringList('${_ns}hens.open', s.map((e) => '$e').toList());
  }

  Set<int> get unlockedLocations =>
      (_p.getStringList('${_ns}plots.open') ?? ['0'])
          .map(int.parse)
          .toSet();
  void unlockLocation(int id) {
    final s = unlockedLocations..add(id);
    _p.setStringList('${_ns}plots.open', s.map((e) => '$e').toList());
  }

  // ---- Upgrades (level 0..maxLevel) ----
  int upgradeLevel(String key) => _p.getInt('${_ns}tune.$key') ?? 0;
  void setUpgradeLevel(String key, int level) => _p.setInt('${_ns}tune.$key', level);

  // ---- Player profile ----
  //
  // Nickname and avatar are optional and purely cosmetic — every screen that
  // reads them tolerates an empty value and falls back to sensible defaults
  // (e.g. the selected chicken portrait for the avatar, "Player" for the nick).

  /// Player-chosen display name. Empty when never set.
  String get nickname => _p.getString('${_ns}nick') ?? '';

  /// Persists a trimmed nickname (empty string clears it).
  Future<void> setNickname(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _p.remove('${_ns}nick');
    } else {
      await _p.setString('${_ns}nick', trimmed);
    }
  }

  /// Absolute path to the current avatar image on disk. Empty when unset.
  String get avatarPath => _p.getString('${_ns}face') ?? '';

  /// Stores the avatar file path. Pass an empty string to clear it.
  Future<void> setAvatarPath(String path) async {
    if (path.isEmpty) {
      await _p.remove('${_ns}face');
    } else {
      await _p.setString('${_ns}face', path);
    }
  }

  // ---- Settings ----
  bool get soundOn => _p.getBool('${_ns}sfx') ?? true;
  set soundOn(bool v) => _p.setBool('${_ns}sfx', v);
  bool get musicOn => _p.getBool('${_ns}music') ?? true;
  set musicOn(bool v) => _p.setBool('${_ns}music', v);
  bool get hapticsOn => _p.getBool('${_ns}buzz') ?? true;
  set hapticsOn(bool v) => _p.setBool('${_ns}buzz', v);

  // ---- Lifetime statistics ----
  int get totalRuns => _p.getInt('${_ns}stat.runs') ?? 0;
  int get totalPlayTime => _p.getInt('${_ns}stat.play') ?? 0; // seconds
  int get lifetimeCoins => _p.getInt('${_ns}stat.seed') ?? 0;
  int get powerupsUsed => _p.getInt('${_ns}stat.amps') ?? 0;
  int get rareEggs => _p.getInt('${_ns}stat.rare') ?? 0;
  int get bestTime => _p.getInt('${_ns}stat.hold') ?? 0; // best survival seconds
  int get bestRunEggs => _p.getInt('${_ns}stat.yolks') ?? 0;
  int get bestRunCoins => _p.getInt('${_ns}stat.bestseed') ?? 0;

  /// Commits the results of a single run to lifetime + daily counters.
  void recordRun({
    required int timeSec,
    required int eggs,
    required int rare,
    required int coins,
    required int powerups,
  }) {
    ensureDaily();
    _p.setInt('${_ns}stat.runs', totalRuns + 1);
    _p.setInt('${_ns}stat.play', totalPlayTime + timeSec);
    _p.setInt('${_ns}stat.seed', lifetimeCoins + coins);
    _p.setInt('${_ns}stat.amps', powerupsUsed + powerups);
    _p.setInt('${_ns}stat.rare', rareEggs + rare);
    if (timeSec > bestTime) _p.setInt('${_ns}stat.hold', timeSec);
    if (eggs > bestRunEggs) _p.setInt('${_ns}stat.yolks', eggs);
    if (coins > bestRunCoins) _p.setInt('${_ns}stat.bestseed', coins);

    _p.setInt('${_ns}day.yolks', dailyEggs + eggs);
    _p.setInt('${_ns}day.seed', dailyCoins + coins);
    _p.setInt('${_ns}day.amps', dailyPowerups + powerups);
    _p.setInt('${_ns}day.runs', dailyRuns + 1);
    _p.setInt('${_ns}day.rare', dailyRare + rare);
    if (timeSec > dailyBestTime) _p.setInt('${_ns}day.hold', timeSec);
  }

  // ---- Daily tasks ----
  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// Resets daily counters when the calendar day changes.
  void ensureDaily() {
    if (_p.getString('${_ns}day.tag') != _today) {
      _p.setString('${_ns}day.tag', _today);
      _p.setInt('${_ns}day.yolks', 0);
      _p.setInt('${_ns}day.seed', 0);
      _p.setInt('${_ns}day.amps', 0);
      _p.setInt('${_ns}day.runs', 0);
      _p.setInt('${_ns}day.rare', 0);
      _p.setInt('${_ns}day.hold', 0);
      _p.setStringList('${_ns}day.claimed', <String>[]);
    }
  }

  /// Deterministic day seed so the active task set is stable within a day.
  int get daySeed {
    final n = DateTime.now();
    return n.year * 1000 + n.month * 40 + n.day;
  }

  int get dailyEggs => _p.getInt('${_ns}day.yolks') ?? 0;
  int get dailyCoins => _p.getInt('${_ns}day.seed') ?? 0;
  int get dailyPowerups => _p.getInt('${_ns}day.amps') ?? 0;
  int get dailyRuns => _p.getInt('${_ns}day.runs') ?? 0;
  int get dailyRare => _p.getInt('${_ns}day.rare') ?? 0;
  int get dailyBestTime => _p.getInt('${_ns}day.hold') ?? 0;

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
      (_p.getStringList('${_ns}day.claimed') ?? <String>[]).toSet();

  bool isDailyClaimed(String id) => claimedDaily.contains(id);

  void claimDaily(String id) {
    final s = claimedDaily..add(id);
    _p.setStringList('${_ns}day.claimed', s.toList());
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
  int get lastStreakDay => _p.getInt('${_ns}gift.cell') ?? 0;

  /// Calendar day of the last claim (YYYY-MM-DD). Empty when never claimed.
  String get lastStreakDate => _p.getString('${_ns}gift.when') ?? '';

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
    _p.setInt('${_ns}gift.cell', day);
    _p.setString('${_ns}gift.when', _today);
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
    _p.setInt('${_ns}seed', 0);
    _p.setStringList('${_ns}hens.open', ['0']);
    _p.setStringList('${_ns}plots.open', ['0']);
    _p.setBool('${_ns}sfx', sound);
    _p.setBool('${_ns}music', music);
    _p.setBool('${_ns}buzz', haptics);
    if (nick.isNotEmpty) _p.setString('${_ns}nick', nick);
    if (avatar.isNotEmpty) _p.setString('${_ns}face', avatar);
  }
}
