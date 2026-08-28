import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'roster.dart';

/// Decodes and caches sprite [ui.Image]s for fast canvas rendering.
/// Everything is bundled, so this works fully offline.
class SpriteCache {
  SpriteCache._();
  static final SpriteCache shared = SpriteCache._();

  final Map<String, ui.Image> _cache = {};

  final List<ui.Image> chickens = []; // portraits 0..7
  final Map<int, ui.Image> skins = {}; // skin index -> image
  final List<ui.Image> eggs = []; // 0..5
  final List<ui.Image> powers = []; // 0..4
  final List<ui.Image> enemies = []; // 0..7
  late ui.Image coin;

  Future<ui.Image> _decode(String path) async {
    if (_cache.containsKey(path)) return _cache[path]!;
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    _cache[path] = frame.image;
    return frame.image;
  }

  Future<List<ui.Image>> _decodeStrip(String folder, int count) {
    return Future.wait<ui.Image>(<Future<ui.Image>>[
      for (var i = 0; i < count; i++) _decode('assets/sprites/$folder/$i.png'),
    ]);
  }

  /// Preloads all sprites required for gameplay + menus.
  Future<void> preload() async {
    chickens.addAll(await _decodeStrip('chickens', kChickens.length));

    final skinJobs = <int, Future<ui.Image>>{
      for (final hen in kChickens)
        hen.skin: _decode('assets/sprites/chicken_skins/${hen.skin}.png'),
    };
    await Future.wait(skinJobs.entries.map((e) async {
      skins[e.key] = await e.value;
    }));

    eggs.addAll(await _decodeStrip('eggs', 6));
    powers.addAll(await _decodeStrip('amplifiers', 5));
    enemies.addAll(await _decodeStrip('enemies', 8));
    coin = await _decode('assets/sprites/coins/0.png');
  }

  /// Lazily loads (and caches) a location background, decoded at a capped
  /// height so we never keep multi-megabyte full-res bitmaps around.
  Future<ui.Image> background(String assetPath) async {
    final key = 'bg:$assetPath';
    final cached = _cache[key];
    if (cached != null) return cached;
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetHeight: 1080,
    );
    final frame = await codec.getNextFrame();
    _cache[key] = frame.image;
    return frame.image;
  }

  ui.Image skinFor(ChickenDef c) => skins[c.skin]!;
}
