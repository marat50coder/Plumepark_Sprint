import 'dart:math';
import 'dart:ui';

import '../yard/roster.dart';
import '../yard/coop_book.dart';

class YolkBit {
  Offset pos;
  final EggDef def;
  double bob;
  YolkBit(this.pos, this.def) : bob = Random().nextDouble() * pi * 2;
}

class SeedBit {
  Offset pos;
  double bob;
  SeedBit(this.pos) : bob = Random().nextDouble() * pi * 2;
}

class AmpBit {
  Offset pos;
  final PowerDef def;
  double bob;
  AmpBit(this.pos, this.def) : bob = Random().nextDouble() * pi * 2;
}

class FoeBit {
  Offset pos;
  final EnemyDef def;
  double angle;
  double wobble;
  FoeBit(this.pos, this.def)
      : angle = 0,
        wobble = Random().nextDouble() * pi * 2;
}

/// Floating text / burst speck for pickup feedback.
class BurstSpeck {
  Offset pos;
  Offset vel;
  double life;
  double maxLife;
  final String? text;
  final Color color;
  final double size;
  BurstSpeck(this.pos, this.vel, this.life, this.color,
      {this.text, this.size = 6})
      : maxLife = life;
}

enum LanePhase { live, rest, done }

enum LaneCue {
  yolk,
  rareYolk,
  seed,
  turbo,
  magnet,
  shield,
  amp,
  alarm,
  arrive,
  fall,
  peak,
}

class LaneLoop {
  LaneLoop({required this.chicken});

  final ChickenDef chicken;
  final _rng = Random();

  // World state (world-space coordinates; player is the camera center).
  Offset player = Offset.zero;
  // Sprites face "down" (+y) by default, so angle 0 = facing the camera.
  double playerAngle = 0;
  Offset _moveDir = Offset.zero;
  double runFrame = 0;

  // Field sizing (kept small & spread out for readability).
  static const int _eggTarget = 11;
  static const int _coinTarget = 6;

  final List<YolkBit> eggs = [];
  final List<SeedBit> coins = [];
  final List<AmpBit> powerups = [];
  final List<FoeBit> enemies = [];
  final List<BurstSpeck> specks = [];

  final Map<PowerType, double> activePowers = {};

  LanePhase state = LanePhase.live;
  double time = 0; // survival seconds
  int eggScore = 0;
  int eggCount = 0;
  int rareEggsCount = 0;
  int powerupsUsedCount = 0;
  int coinsEarned = 0;
  double freezeTimer = 0;
  double scoreX2Timer = 0;
  double _alertCooldown = 0;
  double _powerCooldown = 6; // gap before the first amplifier appears

  Size viewport = const Size(800, 400);

  // Tunables
  double get baseSpeed {
    final upg = CoopBook.shared.upgradeLevel('speed');
    return (188 + upg * 12) * chicken.speedMul;
  }

  double get pickupRadius {
    final upg = CoopBook.shared.upgradeLevel('magnet');
    double r = (54 + upg * 10) * chicken.magnetMul;
    if (activePowers.containsKey(PowerType.magnet)) r += 260;
    return r;
  }

  double get powerDurationMul =>
      1 + CoopBook.shared.upgradeLevel('power') * 0.18;

  double get coinMul {
    double m = 1 + CoopBook.shared.upgradeLevel('coin') * 0.15;
    if (chicken.id == 1) m += 0.25;
    return m;
  }

  bool get invincible =>
      activePowers.containsKey(PowerType.shield) ||
      activePowers.containsKey(PowerType.fly);

  int get score => eggScore + time.floor();

  // Audio / haptics hook wired by the playfield widget.
  void Function(LaneCue cue)? onCue;

  void setInput(Offset dir) {
    _moveDir = dir;
  }

  /// Smoothly rotates [current] toward [target] taking the shortest path.
  double _turnToward(double current, double target, double t) {
    double diff = (target - current) % (2 * pi);
    if (diff > pi) diff -= 2 * pi;
    if (diff < -pi) diff += 2 * pi;
    return current + diff * t.clamp(0.0, 1.0);
  }

  Rect get _spawnRect {
    // A little larger than the (zoomed-out) view so items appear off-screen
    // and drift in, never popping in right in front of the player.
    final w = viewport.width * 1.9;
    final h = viewport.height * 1.9;
    return Rect.fromCenter(center: player, width: w, height: h);
  }

  double get _despawnRadius =>
      (viewport.longestSide) * 1.5 + 220;

  void start() {
    // Seed initial field around the player.
    for (int i = 0; i < _eggTarget; i++) {
      _spawnEgg();
    }
    for (int i = 0; i < _coinTarget; i++) {
      _spawnCoin();
    }
    _spawnEnemy(kEnemies[0]);
  }

  EggDef _pickEgg() {
    final total = kEggs.fold<double>(0, (a, e) => a + e.weight);
    double r = _rng.nextDouble() * total;
    for (final e in kEggs) {
      if (r < e.weight) return e;
      r -= e.weight;
    }
    return kEggs.first;
  }

  /// Finds a spot inside the spawn rect that is clear of the player and, when
  /// [avoid] is given, keeps a minimum gap from existing items so pickups stay
  /// nicely spread out instead of clumping together.
  Offset _findSpot({double minFromPlayer = 130, List<Offset>? avoid, double gap = 96}) {
    final rect = _spawnRect;
    for (int tries = 0; tries < 14; tries++) {
      final p = Offset(
        rect.left + _rng.nextDouble() * rect.width,
        rect.top + _rng.nextDouble() * rect.height,
      );
      if ((p - player).distance < minFromPlayer) continue;
      if (avoid != null && avoid.any((q) => (q - p).distance < gap)) continue;
      return p;
    }
    return player + Offset(160 - _rng.nextDouble() * 320, 160 - _rng.nextDouble() * 320);
  }

  void _spawnEgg() =>
      eggs.add(YolkBit(_findSpot(avoid: eggs.map((e) => e.pos).toList()), _pickEgg()));
  void _spawnCoin() => coins
      .add(SeedBit(_findSpot(avoid: coins.map((c) => c.pos).toList(), gap: 76)));

  void _spawnPower() {
    final def = kPowers[_rng.nextInt(kPowers.length)];
    powerups.add(AmpBit(_findSpot(minFromPlayer: 200), def));
  }

  void _spawnEnemy(EnemyDef def) {
    // Spawn just outside the view. If the hen is running, place newcomers
    // behind her (opposite the run direction) so they join the chase instead
    // of popping up in random spots.
    final dist = viewport.longestSide * 0.85 + 90;
    double ang;
    if (_moveDir.distance > 0.06) {
      final back = atan2(-_moveDir.dy, -_moveDir.dx);
      ang = back + (_rng.nextDouble() - 0.5) * 1.6;
    } else {
      ang = _rng.nextDouble() * pi * 2;
    }
    final pos = player + Offset(cos(ang), sin(ang)) * dist;
    enemies.add(FoeBit(pos, def));
    onCue?.call(LaneCue.arrive);
  }

  double _targetEnemyCount() {
    return (2 + time / 14).clamp(2, 9).toDouble();
  }

  void update(double dt) {
    if (state != LanePhase.live) return;
    _tickClocks(dt);
    _tickHen(dt);
    _pullYolks(dt);
    _pullSeeds(dt);
    _pullAmps(dt);
    _updateEnemies(dt);
    _driftSpecks(dt);
    _maintainField();
  }

  void _tickClocks(double dt) {
    time += dt;
    if (freezeTimer > 0) freezeTimer -= dt;
    if (scoreX2Timer > 0) scoreX2Timer -= dt;
    if (_alertCooldown > 0) _alertCooldown -= dt;
    if (_powerCooldown > 0) _powerCooldown -= dt;
    activePowers.updateAll((k, v) => v - dt);
    activePowers.removeWhere((k, v) => v <= 0);
  }

  void _tickHen(double dt) {
    var speed = baseSpeed;
    if (activePowers.containsKey(PowerType.turbo)) speed *= 1.7;
    if (activePowers.containsKey(PowerType.fly)) speed *= 1.85;
    if (_moveDir.distance <= 0.06) return;
    final dir = _moveDir / _moveDir.distance;
    player += dir * speed * dt;
    final target = atan2(dir.dy, dir.dx) - pi / 2;
    playerAngle = _turnToward(playerAngle, target, dt * 12);
    runFrame += dt * 12;
  }

  void _pullYolks(double dt) {
    final pr = pickupRadius;
    final collectR = 34.0 * chicken.magnetMul;
    for (int i = eggs.length - 1; i >= 0; i--) {
      final e = eggs[i];
      e.bob += dt * 3;
      final toP = player - e.pos;
      final d = toP.distance;
      if (d < pr) {
        e.pos += (toP / (d == 0 ? 1 : d)) * (260 + (pr - d)) * dt;
      }
      if (d < collectR) {
        _collectEgg(e);
        eggs.removeAt(i);
      }
    }
  }

  void _pullSeeds(double dt) {
    final pr = pickupRadius;
    final collectR = 34.0 * chicken.magnetMul;
    for (int i = coins.length - 1; i >= 0; i--) {
      final c = coins[i];
      c.bob += dt * 4;
      final toP = player - c.pos;
      final d = toP.distance;
      if (d < pr) {
        c.pos += (toP / (d == 0 ? 1 : d)) * (300 + (pr - d)) * dt;
      }
      if (d < collectR) {
        final gain = (2 * coinMul).round();
        coinsEarned += gain;
        _addSpeckText(c.pos, '+$gain', const Color(0xFFF5A623));
        onCue?.call(LaneCue.seed);
        coins.removeAt(i);
      }
    }
  }

  void _pullAmps(double dt) {
    final collectR = 34.0 * chicken.magnetMul;
    for (int i = powerups.length - 1; i >= 0; i--) {
      final p = powerups[i];
      p.bob += dt * 3;
      final d = (player - p.pos).distance;
      if (d < collectR + 10) {
        _activatePower(p.def);
        powerups.removeAt(i);
      }
    }
  }

  void _collectEgg(YolkBit e) {
    final mult = scoreX2Timer > 0 ? 2 : 1;
    eggScore += e.def.points * mult;
    eggCount += 1;
    final gain = (e.def.coins * coinMul).round();
    coinsEarned += gain;
    // NB: don't touch SharedPreferences here — persisting on every pickup
    // caused periodic disk-write hitches. Totals are committed in _finalize().
    switch (e.def.effect) {
      case EggEffect.freeze:
        freezeTimer = 3.2;
        break;
      case EggEffect.scoreX2:
        scoreX2Timer = 6;
        break;
      case EggEffect.none:
        break;
    }
    final rare = e.def.id >= 2;
    if (rare) rareEggsCount++;
    onCue?.call(rare ? LaneCue.rareYolk : LaneCue.yolk);
    _addSpeckBurst(e.pos, _eggColor(e.def.id));
    _addSpeckText(e.pos, '+${e.def.points * mult}', _eggColor(e.def.id));
  }

  Color _eggColor(int id) {
    switch (id) {
      case 1:
        return const Color(0xFFF5C518);
      case 2:
        return const Color(0xFF56C6E8);
      case 3:
        return const Color(0xFFE0552B);
      case 4:
        return const Color(0xFF9B6BD8);
      case 5:
        return const Color(0xFFE8B84B);
      default:
        return const Color(0xFFFFFFFF);
    }
  }

  void _activatePower(PowerDef def) {
    powerupsUsedCount++;
    _powerCooldown = 13; // next amplifier can't appear until this elapses
    activePowers[def.type] = def.duration * powerDurationMul;
    switch (def.type) {
      case PowerType.turbo:
        onCue?.call(LaneCue.turbo);
        break;
      case PowerType.magnet:
        onCue?.call(LaneCue.magnet);
        break;
      case PowerType.shield:
      case PowerType.fly:
        onCue?.call(LaneCue.shield);
        break;
      case PowerType.doubleEgg:
        scoreX2Timer = def.duration * powerDurationMul;
        onCue?.call(LaneCue.amp);
        break;
    }
    _addSpeckBurst(player, def.color);
  }

  void _updateEnemies(double dt) {
    // Spawn scaling.
    if (enemies.length < _targetEnemyCount()) {
      final available =
          kEnemies.where((e) => time >= e.spawnAfter).toList();
      final def = available[_rng.nextInt(available.length)];
      _spawnEnemy(def);
      if (_alertCooldown <= 0 && time > 10) {
        onCue?.call(LaneCue.alarm);
        _alertCooldown = 14;
      }
    }

    final diffMul = (1 + time / 240).clamp(1, 1.4);
    final ps = baseSpeed;
    final catchUp = viewport.longestSide * 0.42;
    for (final e in enemies) {
      final toP = player - e.pos;
      final d = toP.distance;
      if (d > 0) {
        final dir = toP / d;
        double sp = e.def.speed * diffMul;
        if (freezeTimer > 0) {
          sp *= 0.4;
        } else if (d > catchUp) {
          // Rubber-band: the farther a pursuer trails, the faster it runs, so
          // the pack always keeps chasing the hen and never gets left behind.
          final over = ((d - catchUp) / catchUp).clamp(0.0, 1.2);
          final chase = ps * (0.9 + 0.25 * over);
          if (chase > sp) sp = chase;
        }
        e.pos += dir * sp * dt;
        e.angle = _turnToward(e.angle, atan2(dir.dy, dir.dx) - pi / 2, dt * 10);
      }
      e.wobble += dt * 8;

      // Collision with player.
      final hitDist = e.def.radius + 24;
      if (d < hitDist) {
        if (invincible) {
          // Push enemy away while shielded.
          e.pos = player - (toP / (d == 0 ? 1 : d)) * (hitDist + 8);
        } else {
          _die();
          return;
        }
      }
    }

    _separateEnemies();

    // Safety cull only: pursuers now keep up, so this rarely fires.
    enemies.removeWhere((e) => (e.pos - player).distance > _despawnRadius * 3.0);
  }

  /// Pushes overlapping pursuers apart so a chasing crowd stays readable as
  /// distinct figures instead of merging into a single blob.
  void _separateEnemies() {
    for (int i = 0; i < enemies.length; i++) {
      final a = enemies[i];
      for (int j = i + 1; j < enemies.length; j++) {
        final b = enemies[j];
        final delta = a.pos - b.pos;
        final dist = delta.distance;
        final minDist = (a.def.radius + b.def.radius) * 0.9 + 8;
        if (dist == 0) {
          // Perfectly stacked: nudge apart deterministically.
          a.pos += Offset(1 + i.toDouble(), 0);
          b.pos -= const Offset(1, 0);
        } else if (dist < minDist) {
          final push = (minDist - dist) / 2;
          final n = delta / dist;
          a.pos += n * push;
          b.pos -= n * push;
        }
      }
    }
  }

  void _die() {
    state = LanePhase.done;
    onCue?.call(LaneCue.fall);
    for (int i = 0; i < 20; i++) {
      final a = _rng.nextDouble() * pi * 2;
      specks.add(BurstSpeck(
        player,
        Offset(cos(a), sin(a)) * (60 + _rng.nextDouble() * 120),
        0.8,
        const Color(0xFFFFFFFF),
        size: 5 + _rng.nextDouble() * 5,
      ));
    }
    _finalize();
  }

  void _finalize() {
    final store = CoopBook.shared;
    store.addEggs(eggCount); // commit the run's eggs once, off the game loop
    store.addCoins(coinsEarned);
    store.recordRun(
      timeSec: time.floor(),
      eggs: eggCount,
      rare: rareEggsCount,
      coins: coinsEarned,
      powerups: powerupsUsedCount,
    );
    if (score > store.highScore) {
      store.highScore = score;
      onCue?.call(LaneCue.peak);
    }
  }

  void _driftSpecks(double dt) {
    for (int i = specks.length - 1; i >= 0; i--) {
      final p = specks[i];
      p.life -= dt;
      p.pos += p.vel * dt;
      p.vel = p.vel * (1 - 2.4 * dt);
      if (p.text != null) p.pos += const Offset(0, -22) * dt;
      if (p.life <= 0) specks.removeAt(i);
    }
  }

  void _addSpeckBurst(Offset at, Color color) {
    for (int i = 0; i < 9; i++) {
      final a = _rng.nextDouble() * pi * 2;
      specks.add(BurstSpeck(
        at,
        Offset(cos(a), sin(a)) * (60 + _rng.nextDouble() * 90),
        0.5,
        color,
        size: 4 + _rng.nextDouble() * 4,
      ));
    }
  }

  void _addSpeckText(Offset at, String text, Color color) {
    specks.add(BurstSpeck(at, const Offset(0, -10), 0.9, color, text: text));
  }

  void _maintainField() {
    // Remove far items.
    eggs.removeWhere((e) => (e.pos - player).distance > _despawnRadius);
    coins.removeWhere((c) => (c.pos - player).distance > _despawnRadius);
    powerups.removeWhere((p) => (p.pos - player).distance > _despawnRadius);

    // Refill.
    while (eggs.length < _eggTarget) {
      _spawnEgg();
    }
    while (coins.length < _coinTarget) {
      _spawnCoin();
    }
    // Amplifiers are gated by a cooldown so they feel earned, not spammy.
    if (powerups.isEmpty && _powerCooldown <= 0 && _rng.nextDouble() < 0.02) {
      _spawnPower();
    }
  }
}
