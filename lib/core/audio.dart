import 'package:audioplayers/audioplayers.dart';
import 'storage.dart';

/// Sound effect keys mapped to bundled mp3 assets.
enum Sfx {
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

const Map<Sfx, String> _paths = {
  Sfx.click: '$_base/UI_button_click_asset.mp3',
  Sfx.egg: '$_base/collecting_default_egg_asset.mp3',
  Sfx.rareEgg: '$_base/collecting_rare_egg_asset.mp3',
  Sfx.coin: '$_base/collecting_shiny_gold_coins_asset.mp3',
  Sfx.turbo: '$_base/activating_turbo_speed_asset.mp3',
  Sfx.magnet: '$_base/activating_a_magnet_power_asset.mp3',
  Sfx.shield: '$_base/activating_a_protective_shield_asset.mp3',
  Sfx.power: '$_base/activating_a_gameplay_power_asset.mp3',
  Sfx.alert: '$_base/alert__increasing_danger_asset.mp3',
  Sfx.spawn: '$_base/spawn_enemy_asset.mp3',
  Sfx.hit: '$_base/hit_enemy_asset.mp3',
  Sfx.defeat: '$_base/defeat_jingle_asset.mp3',
  Sfx.victory: '$_base/victory_jingle_asset.mp3',
  Sfx.record: '$_base/new_record_asset.mp3',
  Sfx.mission: '$_base/mission_complete_asset.mp3',
  Sfx.boss: '$_base/boss_arrival_asset.mp3',
  Sfx.unlockLocation: '$_base/unlock_location_asset.mp3',
  Sfx.unlockChicken: '$_base/unlock_new_chicken_asset.mp3',
};

/// Effects fired rapidly during play get a small ring of players so several
/// can overlap cleanly (e.g. sweeping up a line of eggs under a magnet).
const Set<Sfx> _hotSfx = {Sfx.egg, Sfx.coin, Sfx.rareEgg, Sfx.click};

/// Per-clip mix levels, baked into the players once at init so a pickup only
/// costs a single native resume() call (no per-hit setVolume round-trip).
const Map<Sfx, double> _volumes = {
  Sfx.egg: 0.7,
  Sfx.rareEgg: 0.85,
  Sfx.coin: 0.5,
  Sfx.alert: 0.6,
  Sfx.spawn: 0.35,
  Sfx.click: 0.7,
};

double _volFor(Sfx s) => _volumes[s] ?? 1.0;

/// Low-latency SFX manager. Every clip is decoded into a native low-latency
/// player up-front (during the loading screen), so triggering a sound at
/// pickup time is instant and never stutters — and every pickup gets a sound.
class Audio {
  Audio._();
  static final Audio instance = Audio._();

  final Map<Sfx, List<AudioPlayer>> _players = {};
  final Map<Sfx, int> _idx = {};
  final Map<Sfx, double> _vol = {}; // last volume applied to a clip's players
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    // Build every clip's player(s) in parallel to keep startup fast.
    await Future.wait(_paths.entries.map((entry) async {
      final count = _hotSfx.contains(entry.key) ? 3 : 1;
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

  void play(Sfx sfx, {double? volume}) {
    if (!_ready || !GameStore.instance.soundOn) return;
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
