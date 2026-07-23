import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/game_data.dart';
import 'engine.dart';

class GamePainter extends CustomPainter {
  final GameEngine engine;
  final ui.Image background;
  final AssetBank bank;

  GamePainter(this.engine, this.background, this.bank, {super.repaint});

  // World->screen zoom. <1 shows more of the world so gameplay reads better.
  static const double _zoom = 0.82;

  // Shared paints (avoid per-draw allocations across the ~25 sprites/frame).
  static final Paint _imgPaint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _shadowPaint = Paint()
    ..color = const Color(0x2B000000); // soft, blur-free for performance
  static final Paint _glowPaint = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

  // Vignette shader is expensive to build, so cache it per size.
  static Size? _vigSize;
  static Paint? _vigPaint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final camTopLeft = engine.player - center;

    Offset toScreen(Offset world) => world - camTopLeft;

    // Everything (background + world sprites) is drawn under a zoom transform
    // anchored on the player so the hen stays centered.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(_zoom);
    canvas.translate(-center.dx, -center.dy);

    _paintBackground(canvas, size, camTopLeft);

    // Faint pickup radius when magnet is active.
    if (engine.activePowers.containsKey(PowerType.magnet)) {
      final paint = Paint()
        ..color = AppColorsRef.danger.withValues(alpha: 0.10)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, engine.pickupRadius, paint);
    }

    // Collectibles: coins, eggs, powerups (with soft shadow).
    for (final c in engine.coins) {
      final p = toScreen(c.pos);
      final bob = sin(c.bob) * 3;
      _shadow(canvas, p + const Offset(0, 13), 14);
      _sprite(canvas, bank.coin, p + Offset(0, bob), 28);
    }
    for (final e in engine.eggs) {
      final p = toScreen(e.pos);
      final bob = sin(e.bob) * 3;
      _shadow(canvas, p + const Offset(0, 15), 14);
      _sprite(canvas, bank.eggs[e.def.id], p + Offset(0, bob), 38);
    }
    for (final pu in engine.powerups) {
      final p = toScreen(pu.pos);
      final bob = sin(pu.bob) * 4;
      _glow(canvas, p + Offset(0, bob), 32, pu.def.color);
      _sprite(canvas, bank.powers[pu.def.sprite], p + Offset(0, bob), 48);
    }

    // Enemies.
    for (final en in engine.enemies) {
      final p = toScreen(en.pos);
      final wob = sin(en.wobble) * 0.05;
      _shadow(canvas, p + const Offset(0, 18), en.def.radius * 0.85);
      _sprite(canvas, bank.enemies[en.def.sprite], p, en.def.radius * 2.0,
          rotation: en.angle + wob);
    }

    // Player with shield / trail.
    final pp = center;
    if (engine.activePowers.containsKey(PowerType.shield)) {
      _glow(canvas, pp, 44, AppColorsRef.cyan, strength: 0.5);
    }
    _shadow(canvas, pp + const Offset(0, 20), 24);
    final bounce = sin(engine.runFrame) * 2.5;
    _sprite(canvas, bank.skinFor(engine.chicken), pp + Offset(0, bounce), 62,
        rotation: engine.playerAngle);

    // Particles.
    for (final part in engine.particles) {
      final p = toScreen(part.pos);
      final t = (part.life / part.maxLife).clamp(0.0, 1.0);
      if (part.text != null) {
        _text(canvas, part.text!, p, part.color.withValues(alpha: t));
      } else {
        final paint = Paint()..color = part.color.withValues(alpha: t);
        canvas.drawCircle(p, part.size * t, paint);
      }
    }

    canvas.restore();

    // Gentle vignette so sprites pop (drawn in screen space, un-zoomed).
    if (_vigSize != size || _vigPaint == null) {
      _vigSize = size;
      _vigPaint = Paint()
        ..shader = RadialGradient(
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.18)],
          stops: const [0.62, 1.0],
        ).createShader(Offset.zero & size);
    }
    canvas.drawRect(Offset.zero & size, _vigPaint!);
  }

  void _paintBackground(Canvas canvas, Size size, Offset camTopLeft) {
    final imgW = background.width.toDouble();
    final imgH = background.height.toDouble();
    final tileH = size.height * 1.15;
    final tileW = tileH * (imgW / imgH);

    // Expand coverage to fill the zoomed-out view.
    const inv = 1 / _zoom;
    final coverW = size.width * inv;
    final coverH = size.height * inv;
    final originX = camTopLeft.dx - (coverW - size.width) / 2;
    final originY = camTopLeft.dy - (coverH - size.height) / 2;

    final i0 = (originX / tileW).floor();
    final j0 = (originY / tileH).floor();
    final i1 = ((originX + coverW) / tileW).ceil();
    final j1 = ((originY + coverH) / tileH).ceil();

    final src = Rect.fromLTWH(0, 0, imgW, imgH);
    final dst = Rect.fromLTWH(0, 0, tileW, tileH);

    // Mirror alternate tiles so the (non-seamless) scene tiles without hard
    // edges: shared borders always meet their own mirror image.
    for (int i = i0; i <= i1; i++) {
      for (int j = j0; j <= j1; j++) {
        final sx = i * tileW - camTopLeft.dx;
        final sy = j * tileH - camTopLeft.dy;
        final flipX = (i & 1) != 0;
        final flipY = (j & 1) != 0;
        canvas.save();
        canvas.translate(sx + (flipX ? tileW : 0), sy + (flipY ? tileH : 0));
        canvas.scale(flipX ? -1.0 : 1.0, flipY ? -1.0 : 1.0);
        canvas.drawImageRect(background, src, dst, _imgPaint);
        canvas.restore();
      }
    }
  }

  void _sprite(Canvas canvas, ui.Image img, Offset center, double targetW,
      {double rotation = 0}) {
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final scale = targetW / iw;
    final w = iw * scale;
    final h = ih * scale;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (rotation != 0) canvas.rotate(rotation);
    final dst = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, iw, ih), dst, _imgPaint);
    canvas.restore();
  }

  void _shadow(Canvas canvas, Offset center, double radius) {
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 2, height: radius * 0.8),
      _shadowPaint,
    );
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color,
      {double strength = 0.35}) {
    _glowPaint.color = color.withValues(alpha: strength);
    canvas.drawCircle(center, radius, _glowPaint);
  }

  void _text(Canvas canvas, String text, Offset pos, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Baloo2',
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: color,
          shadows: const [Shadow(color: Colors.black26, blurRadius: 3)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

/// Local color refs to avoid importing theme into the painter.
class AppColorsRef {
  static const danger = Color(0xFFE0552B);
  static const cyan = Color(0xFF35B7C7);
}
