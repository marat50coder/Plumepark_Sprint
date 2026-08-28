import 'package:shared_preferences/shared_preferences.dart';
import 'roster.dart';

/// Namespaced prefs keys. Isolated from the old flat names (`coins`,
/// `highScore`, …) so the on-disk fingerprint is unique to this build.
const String _ns = 'pps.yard.';
const String _kSeed = '${_ns}seed';
const String _kPeak = '${_ns}peak';
const String _kYolks = '${_ns}yolks';
const String _kHen = '${_ns}hen';
const String _kPlot = '${_ns}plot';
const String _kHensOpen = '${_ns}hens.open';
const String _kPlotsOpen = '${_ns}plots.open';
const String _kTune = '${_ns}tune.';
const String _kNick = '${_ns}nick';
const String _kFace = '${_ns}face';
const String _kSfxOn = '${_ns}sfx';
const String _kTuneOn = '${_ns}music';
const String _kBuzz = '${_ns}buzz';
const String _kRuns = '${_ns}stat.runs';
const String _kPlay = '${_ns}stat.play';
const String _kLifeSeed = '${_ns}stat.seed';
const String _kAmps = '${_ns}stat.amps';
const String _kRare = '${_ns}stat.rare';
const String _kBestHold = '${_ns}stat.hold';
const String _kBestYolks = '${_ns}stat.yolks';
const String _kBestSeed = '${_ns}stat.bestseed';
const String _kDayTag = '${_ns}day.tag';
const String _kDayYolks = '${_ns}day.yolks';
const String _kDaySeed = '${_ns}day.seed';
const String _kDayAmps = '${_ns}day.amps';
const String _kDayRuns = '${_ns}day.runs';
const String _kDayRare = '${_ns}day.rare';
const String _kDayHold = '${_ns}day.hold';
const String _kDayClaimed = '${_ns}day.claimed';
const String _kStreakSlot = '${_ns}gift.slot';
const String _kStreakWhen = '${_ns}gift.when';

String _calendarTag(DateTime n) {
  final m = n.month.toString().padLeft(2, '0');
  final d = n.day.toString().padLeft(2, '0');
  return '${n.year}-$m-$d';
}

/// Persistent ledger for coins, unlocks, profile and daily gifts.
/// Fully offline (SharedPreferences).
class CoopBook {
  CoopBook._();
  static final CoopBook shared = CoopBook._();

  late SharedPreferences _box;

  Future<void> init() async {
    _box = await SharedPreferences.getInstance();
    await _ensureDefaults();
  }

  Future<void> _ensureDefaults() async {
    if (!_box.containsKey(_kSeed)) await _box.setInt(_kSeed, 0);
    if (!_box.containsKey(_kHensOpen)) {
      await _box.setStringList(_kHensOpen, const <String>['0']);
    }
    if (!_box.containsKey(_kPlotsOpen)) {
      await _box.setStringList(_kPlotsOpen, const <String>['0']);
    }
  }

  int _readInt(String key) => _box.getInt(key) ?? 0;
  Future<void> _writeInt(String key, int value) => _box.setInt(key, value);

  // ---- Coins (still exposed as `coins` so call sites stay readable) ----
  int get coins {
    final n = _readInt(_kSeed);
    return n < 0 ? 0 : n;
  }

  set coins(int v) {
    _writeInt(_kSeed, v < 0 ? 0 : v);
  }

  void addCoins(int v) => coins = coins + v;

  bool spend(int v) {
    final have = coins;
    if (v > have) return false;
    coins = have - v;
    return true;
  }

  int get highScore => _readInt(_kPeak);
  set highScore(int v) => _writeInt(_kPeak, v);

  int get totalEggs => _readInt(_kYolks);
  void addEggs(int v) => _writeInt(_kYolks, totalEggs + v);

  int get selectedChicken {
    final raw = _readInt(_kHen);
    final max = kChickens.length - 1;
    if (raw < 0) return 0;
    if (raw > max) return max;
    return raw;
  }

  set selectedChicken(int v) => _writeInt(_kHen, v);

  int get selectedLocation => _readInt(_kPlot);
  set selectedLocation(int v) => _writeInt(_kPlot, v);

  Set<int> _parseIdSet(String key, {required bool clampToRoster}) {
    final raw = _box.getStringList(key) ?? const <String>['0'];
    final out = <int>{};
    for (final token in raw) {
      final id = int.tryParse(token);
      if (id == null) continue;
      if (clampToRoster && (id < 0 || id >= kChickens.length)) continue;
      out.add(id);
    }
    return out;
  }

  Set<int> get unlockedChickens =>
      _parseIdSet(_kHensOpen, clampToRoster: true);

  void unlockChicken(int id) {
    final next = unlockedChickens..add(id);
    _box.setStringList(_kHensOpen, next.map((e) => '$e').toList());
  }

  Set<int> get unlockedLocations =>
      _parseIdSet(_kPlotsOpen, clampToRoster: false);

  void unlockLocation(int id) {
    final next = unlockedLocations..add(id);
    _box.setStringList(_kPlotsOpen, next.map((e) => '$e').toList());
  }

  int upgradeLevel(String key) => _readInt('$_kTune$key');
  void setUpgradeLevel(String key, int level) => _writeInt('$_kTune$key', level);

  String get nickname => _box.getString(_kNick) ?? '';

  Future<void> setNickname(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _box.remove(_kNick);
      return;
    }
    await _box.setString(_kNick, trimmed);
  }

  String get avatarPath => _box.getString(_kFace) ?? '';

  Future<void> setAvatarPath(String path) async {
    if (path.isEmpty) {
      await _box.remove(_kFace);
      return;
    }
    await _box.setString(_kFace, path);
  }

  bool get soundOn => _box.getBool(_kSfxOn) ?? true;
  set soundOn(bool v) => _box.setBool(_kSfxOn, v);
  bool get musicOn => _box.getBool(_kTuneOn) ?? true;
  set musicOn(bool v) => _box.setBool(_kTuneOn, v);
  bool get hapticsOn => _box.getBool(_kBuzz) ?? true;
  set hapticsOn(bool v) => _box.setBool(_kBuzz, v);

  int get totalRuns => _readInt(_kRuns);
  int get totalPlayTime => _readInt(_kPlay);
  int get lifetimeCoins => _readInt(_kLifeSeed);
  int get powerupsUsed => _readInt(_kAmps);
  int get rareEggs => _readInt(_kRare);
  int get bestTime => _readInt(_kBestHold);
  int get bestRunEggs => _readInt(_kBestYolks);
  int get bestRunCoins => _readInt(_kBestSeed);

  void recordRun({
    required int timeSec,
    required int eggs,
    required int rare,
    required int coins,
    required int powerups,
  }) {
    ensureDaily();
    _writeInt(_kRuns, totalRuns + 1);
    _writeInt(_kPlay, totalPlayTime + timeSec);
    _writeInt(_kLifeSeed, lifetimeCoins + coins);
    _writeInt(_kAmps, powerupsUsed + powerups);
    _writeInt(_kRare, rareEggs + rare);
    if (timeSec > bestTime) _writeInt(_kBestHold, timeSec);
    if (eggs > bestRunEggs) _writeInt(_kBestYolks, eggs);
    if (coins > bestRunCoins) _writeInt(_kBestSeed, coins);

    _writeInt(_kDayYolks, dailyEggs + eggs);
    _writeInt(_kDaySeed, dailyCoins + coins);
    _writeInt(_kDayAmps, dailyPowerups + powerups);
    _writeInt(_kDayRuns, dailyRuns + 1);
    _writeInt(_kDayRare, dailyRare + rare);
    if (timeSec > dailyBestTime) _writeInt(_kDayHold, timeSec);
  }

  String get _today => _calendarTag(DateTime.now());

  void ensureDaily() {
    if (_box.getString(_kDayTag) == _today) return;
    _box.setString(_kDayTag, _today);
    _writeInt(_kDayYolks, 0);
    _writeInt(_kDaySeed, 0);
    _writeInt(_kDayAmps, 0);
    _writeInt(_kDayRuns, 0);
    _writeInt(_kDayRare, 0);
    _writeInt(_kDayHold, 0);
    _box.setStringList(_kDayClaimed, <String>[]);
  }

  int get daySeed {
    final n = DateTime.now();
    return n.year * 1000 + n.month * 40 + n.day;
  }

  int get dailyEggs => _readInt(_kDayYolks);
  int get dailyCoins => _readInt(_kDaySeed);
  int get dailyPowerups => _readInt(_kDayAmps);
  int get dailyRuns => _readInt(_kDayRuns);
  int get dailyRare => _readInt(_kDayRare);
  int get dailyBestTime => _readInt(_kDayHold);

  int dailyMetric(String metric) {
    return switch (metric) {
      'eggs' => dailyEggs,
      'coins' => dailyCoins,
      'powerups' => dailyPowerups,
      'runs' => dailyRuns,
      'rare' => dailyRare,
      'time' => dailyBestTime,
      _ => 0,
    };
  }

  Set<String> get claimedDaily =>
      (_box.getStringList(_kDayClaimed) ?? <String>[]).toSet();

  bool isDailyClaimed(String id) => claimedDaily.contains(id);

  void claimDaily(String id) {
    final next = claimedDaily..add(id);
    _box.setStringList(_kDayClaimed, next.toList());
  }

  static const List<int> kStreakRewards = <int>[
    25, 40, 60, 90, 130, 180, 300,
  ];

  int get streakCycleLength => kStreakRewards.length;

  int get lastStreakDay => _readInt(_kStreakSlot);

  String get lastStreakDate => _box.getString(_kStreakWhen) ?? '';

  bool get canClaimStreak => lastStreakDate != _today;

  int get nextStreakDay {
    if (!canClaimStreak) return lastStreakDay;
    if (lastStreakDay == 0) return 1;
    if (!_isYesterday(lastStreakDate)) return 1;
    return (lastStreakDay % streakCycleLength) + 1;
  }

  int get nextStreakReward => kStreakRewards[nextStreakDay - 1];

  int claimStreak() {
    if (!canClaimStreak) return 0;
    final day = nextStreakDay;
    final reward = kStreakRewards[day - 1];
    _writeInt(_kStreakSlot, day);
    _box.setString(_kStreakWhen, _today);
    addCoins(reward);
    return reward;
  }

  bool _isYesterday(String isoDate) {
    if (isoDate.isEmpty) return false;
    return isoDate == _calendarTag(DateTime.now().subtract(const Duration(days: 1)));
  }

  Future<void> resetProgress() async {
    final sound = soundOn;
    final music = musicOn;
    final haptics = hapticsOn;
    final nick = nickname;
    final avatar = avatarPath;
    await _box.clear();
    await _writeInt(_kSeed, 0);
    await _box.setStringList(_kHensOpen, const <String>['0']);
    await _box.setStringList(_kPlotsOpen, const <String>['0']);
    await _box.setBool(_kSfxOn, sound);
    await _box.setBool(_kTuneOn, music);
    await _box.setBool(_kBuzz, haptics);
    if (nick.isNotEmpty) await _box.setString(_kNick, nick);
    if (avatar.isNotEmpty) await _box.setString(_kFace, avatar);
  }
}
