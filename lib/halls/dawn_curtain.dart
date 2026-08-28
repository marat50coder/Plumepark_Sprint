import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart';
import '../yard/chirps.dart';
import '../yard/coop_book.dart';
import '../yard/sprites.dart';
import '../yard/tint.dart';
import 'coop_foyer.dart';

class DawnCurtain extends StatefulWidget {
  const DawnCurtain({super.key});

  @override
  State<DawnCurtain> createState() => _DawnCurtainState();
}

class _DawnCurtainState extends State<DawnCurtain> {
  // Non-zero seed so the yellow fill is visible on the first frame.
  double _fill = 0.07;
  bool _warm = false;
  bool _leaving = false;
  double _clock = 0;
  Timer? _pulse;
  int _ellipsis = 0;
  double _ellipsisAcc = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_warmAssets());
    _pulse = Timer.periodic(const Duration(milliseconds: 48), _onPulse);
  }

  Future<void> _warmAssets() async {
    try {
      await Future.wait<void>(<Future<void>>[
        CoopBook.shared.init(),
        Chirps.shared.init(),
        SpriteCache.shared.preload(),
      ]);
    } catch (_) {
      // Optional assets must never trap the player on this curtain.
    }
    if (mounted) _warm = true;
  }

  void _onPulse(Timer t) {
    const step = 0.048;
    _clock += step;
    _ellipsisAcc += step;
    if (_ellipsisAcc >= 0.32) {
      _ellipsisAcc = 0;
      _ellipsis = (_ellipsis + 1) % 4;
    }
    if (_clock > 8.7) _warm = true;

    final ceiling = _warm ? 1.0 : 0.9;
    _fill += (ceiling - _fill) * 0.11 + 0.007;
    if (_fill > 1) _fill = 1;

    if (_warm && _fill >= 0.995 && !_leaving) {
      _fill = 1;
      unawaited(_handoff());
    }
    if (mounted) setState(() {});
  }

  Future<void> _handoff() async {
    _leaving = true;
    _pulse?.cancel();
    if (mounted) setState(() => _fill = 1);
    await Future<void>.delayed(const Duration(milliseconds: 360));
    await pinWideStage();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const CoopFoyer(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _pulse?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: YardTint.skyBottom,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final wide = orientation == Orientation.landscape;
          final art = wide
              ? 'assets/Plumepark_Sprint_additional_assets/Horizontal_Loading_Screen.webp'
              : 'assets/Plumepark_Sprint_additional_assets/Vertical_Loading_Screen.webp';
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(art, fit: BoxFit.cover, gaplessPlayback: true),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: wide ? 0.28 : 0.22),
                      ],
                    ),
                  ),
                ),
              ),
              wide ? _wideMeter() : _tallMeter(),
            ],
          );
        },
      ),
    );
  }

  String get _caption => 'Loading${'.' * _ellipsis}';
  int get _pct => (_fill * 100).round();

  Widget _tallMeter() {
    return Align(
      alignment: const Alignment(0, 0.78),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _captionLabel(26),
            const SizedBox(height: 16),
            _FillRail(value: _fill, thickness: 22),
            const SizedBox(height: 12),
            _pctLabel(22),
          ],
        ),
      ),
    );
  }

  Widget _wideMeter() {
    return Align(
      alignment: const Alignment(0, 0.92),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _captionLabel(20),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _FillRail(value: _fill, thickness: 14),
            ),
            const SizedBox(height: 6),
            _pctLabel(16),
          ],
        ),
      ),
    );
  }

  Widget _captionLabel(double size) {
    return Text(
      _caption,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: Colors.white,
        letterSpacing: 1.5,
        shadows: const [
          Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
    );
  }

  Widget _pctLabel(double size) {
    return Text(
      '$_pct%',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontWeight: FontWeight.w600,
        fontSize: size,
        color: Colors.white,
        shadows: const [
          Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 1)),
        ],
      ),
    );
  }
}

class _FillRail extends StatelessWidget {
  const _FillRail({required this.value, required this.thickness});

  final double value;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final h = thickness;
    final shown = value.clamp(0.07, 1.0);
    return Container(
      height: h,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(h),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(h),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: shown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD84D), YardTint.gold, YardTint.goldDeep],
                ),
                borderRadius: BorderRadius.circular(h),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                  heightFactor: 0.45,
                  widthFactor: 1,
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: h * 0.4,
                      vertical: h * 0.12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(h),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
