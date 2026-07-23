import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'game_data.dart';

/// Decodes and caches sprite [ui.Image]s for fast canvas rendering.
/// Everything is bundled, so this works fully offline.
class AssetBank {
  AssetBank._();
  static final AssetBank instance = AssetBank._();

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

  /// Preloads all sprites required for gameplay + menus.
  Future<void> preload() async {
    for (int i = 0; i < kChickens.length; i++) {
      chickens.add(await _decode('assets/sprites/chickens/$i.png'));
    }
    // Skins actually referenced by chicken defs.
    for (final c in kChickens) {
      skins[c.skin] = await _decode('assets/sprites/chicken_skins/${c.skin}.png');
    }
    for (int i = 0; i < 6; i++) {
      eggs.add(await _decode('assets/sprites/eggs/$i.png'));
    }
    for (int i = 0; i < 5; i++) {
      powers.add(await _decode('assets/sprites/amplifiers/$i.png'));
    }
    for (int i = 0; i < 8; i++) {
      enemies.add(await _decode('assets/sprites/enemies/$i.png'));
    }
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
