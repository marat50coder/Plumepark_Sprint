import 'package:audioplayers/audioplayers.dart';
import 'coop_book.dart';

/// Sound effect keys mapped to bundled mp3 assets.
enum Chirp {
  click,
  egg,
  rareEgg,
  coin,
  turbo,
  magnet,
  shield,
  power,
  alert,
  spawn,
  hit,
  defeat,
  victory,
  record,
  mission,
  boss,
  unlockLocation,
  unlockChicken,
}

const _base = 'Plumepark_Sprint_sounds_assets';

const Map<Chirp, String> _paths = {
  Chirp.click: '$_base/UI_button_click_asset.mp3',
  Chirp.egg: '$_base/collecting_default_egg_asset.mp3',
  Chirp.rareEgg: '$_base/collecting_rare_egg_asset.mp3',
  Chirp.coin: '$_base/collecting_shiny_gold_coins_asset.mp3',
  Chirp.turbo: '$_base/activating_turbo_speed_asset.mp3',
  Chirp.magnet: '$_base/activating_a_magnet_power_asset.mp3',
  Chirp.shield: '$_base/activating_a_protective_shield_asset.mp3',
  Chirp.power: '$_base/activating_a_gameplay_power_asset.mp3',
  Chirp.alert: '$_base/alert__increasing_danger_asset.mp3',
  Chirp.spawn: '$_base/spawn_enemy_asset.mp3',
  Chirp.hit: '$_base/hit_enemy_asset.mp3',
  Chirp.defeat: '$_base/defeat_jingle_asset.mp3',
  Chirp.victory: '$_base/victory_jingle_asset.mp3',
  Chirp.record: '$_base/new_record_asset.mp3',
  Chirp.mission: '$_base/mission_complete_asset.mp3',
  Chirp.boss: '$_base/boss_arrival_asset.mp3',
  Chirp.unlockLocation: '$_base/unlock_location_asset.mp3',
  Chirp.unlockChicken: '$_base/unlock_new_chicken_asset.mp3',
};

/// Effects fired rapidly during play get a small ring of players so several
/// can overlap cleanly (e.g. sweeping up a line of eggs under a magnet).
const Set<Chirp> _busyRing = {Chirp.egg, Chirp.coin, Chirp.rareEgg, Chirp.click};

/// Per-clip mix levels, baked into the players once at init so a pickup only
/// costs a single native resume() call (no per-hit setVolume round-trip).
const Map<Chirp, double> _volumes = {
  Chirp.egg: 0.7,
  Chirp.rareEgg: 0.85,
  Chirp.coin: 0.5,
  Chirp.alert: 0.6,
  Chirp.spawn: 0.35,
  Chirp.click: 0.7,
};

double _volFor(Chirp s) => _volumes[s] ?? 1.0;

/// Low-latency SFX manager. Every clip is decoded into a native low-latency
/// player up-front (during the loading screen), so triggering a sound at
/// pickup time is instant and never stutters — and every pickup gets a sound.
class Chirps {
  Chirps._();
  static final Chirps shared = Chirps._();

  final Map<Chirp, List<AudioPlayer>> _players = {};
  final Map<Chirp, int> _idx = {};
  final Map<Chirp, double> _vol = {}; // last volume applied to a clip's players
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    // Build every clip's player(s) in parallel to keep startup fast.
    await Future.wait(_paths.entries.map((entry) async {
      final count = _busyRing.contains(entry.key) ? 3 : 1;
      final vol = _volFor(entry.key);
      final ring = <AudioPlayer>[];
      for (int i = 0; i < count; i++) {
        final p = AudioPlayer(playerId: '${entry.key.name}_$i');
        try {
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setVolume(vol); // bake the mix level once, up-front
          await p.setSource(AssetSource(entry.value)); // preload / decode now
        } catch (_) {}
        ring.add(p);
      }
      _players[entry.key] = ring;
      _idx[entry.key] = 0;
      _vol[entry.key] = vol;
    }));
    _ready = true;
  }

  void play(Chirp sfx, {double? volume}) {
    if (!_ready || !CoopBook.shared.soundOn) return;
    final ring = _players[sfx];
    if (ring == null || ring.isEmpty) return;
    final i = _idx[sfx]!;
    _idx[sfx] = (i + 1) % ring.length;
    final p = ring[i];
    // Only touch volume when it actually differs from what's already baked in,
    // so the common pickup path is a single native resume() with no round-trip.
    final want = volume ?? _volFor(sfx);
    if ((_vol[sfx]! - want).abs() > 0.02) {
      _vol[sfx] = want;
      p.setVolume(want);
    }
    // Fire-and-forget: never await on the game loop. In low-latency mode
    // resume() replays the already-loaded clip from the start instantly.
    p.resume();
  }

  void dispose() {
    for (final ring in _players.values) {
      for (final p in ring) {
        p.dispose();
      }
    }
    _players.clear();
    _idx.clear();
    _vol.clear();
    _ready = false;
  }
}
