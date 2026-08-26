import 'dart:async';
import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../main.dart';
import 'menu_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  // Kick off with a small non-zero fill so the yellow bar is visible on the
  // very first frame instead of showing an empty pill for ~100ms.
  double _progress = 0.06;
  bool _assetsReady = false;
  bool _finishing = false;
  double _elapsed = 0;
  Timer? _ticker;
  int _dots = 0;
  double _dotAcc = 0;

  @override
  void initState() {
    super.initState();
    _preload();
    _ticker = Timer.periodic(const Duration(milliseconds: 60), _tick);
  }

  Future<void> _preload() async {
    try {
      await GameStore.instance.init();
      await Audio.instance.init();
      await AssetBank.instance.preload();
    } catch (_) {
      // Even if something optional fails, don't block the player forever.
    }
    if (mounted) _assetsReady = true;
  }

  void _tick(Timer t) {
    const dt = 0.06;
    _elapsed += dt;

    // Animated dots for the "Loading" label.
    _dotAcc += dt;
    if (_dotAcc >= 0.35) {
      _dotAcc = 0;
      _dots = (_dots + 1) % 4;
    }

    // Safety: never exceed 10 seconds on the loading screen.
    if (_elapsed > 9.4) _assetsReady = true;

    // Ease toward target; the constant term guarantees the bar always moves,
    // so it can never freeze short of completion.
    final target = _assetsReady ? 1.0 : 0.92;
    _progress += (target - _progress) * 0.08 + 0.006;
    if (_progress > 1) _progress = 1;

    if (_assetsReady && _progress >= 0.999 && !_finishing) {
      _progress = 1.0;
      _finish();
    }
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    _finishing = true;
    _ticker?.cancel();
    if (mounted) setState(() => _progress = 1.0);
    // Let the player briefly see 100%.
    await Future.delayed(const Duration(milliseconds: 380));
    await lockLandscape();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, a, _) => const MenuScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final landscape = orientation == Orientation.landscape;
          final bg = landscape
              ? 'assets/Plumepark_Sprint_additional_assets/Horizontal_Loading_Screen.webp'
              : 'assets/Plumepark_Sprint_additional_assets/Vertical_Loading_Screen.webp';
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(bg, fit: BoxFit.cover, gaplessPlayback: true),
              // Soft scrim at the bottom to make the bar readable.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: landscape ? 0.28 : 0.22),
                      ],
                    ),
                  ),
                ),
              ),
              landscape ? _landscapeBar() : _portraitBar(),
            ],
          );
        },
      ),
    );
  }

  String get _label => 'Loading${'.' * _dots}';
  int get _percent => (_progress * 100).round();

  Widget _portraitBar() {
    return Align(
      alignment: const Alignment(0, 0.78),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _loadingLabel(26),
            const SizedBox(height: 16),
            _ProgressBar(progress: _progress, height: 22),
            const SizedBox(height: 12),
            _percentLabel(22),
          ],
        ),
      ),
    );
  }

  Widget _landscapeBar() {
    // Smaller bar pinned to the bottom of the screen; text + numbers centered.
    return Align(
      alignment: const Alignment(0, 0.92),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _loadingLabel(20),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _ProgressBar(progress: _progress, height: 14),
            ),
            const SizedBox(height: 6),
            _percentLabel(16),
          ],
        ),
      ),
    );
  }

  Widget _loadingLabel(double size) {
    return Text(
      _label,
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

  Widget _percentLabel(double size) {
    return Text(
      '$_percent%',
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

/// Animated fill bar for the loading screen.
///
/// The width is smoothly interpolated with a [TweenAnimationBuilder] so
/// each jump of the outer `_progress` value eases in over ~220ms instead
/// of ticking in 60ms steps. A subtle glossy highlight sits on top for a
/// little 3D depth. No moving stripes — the fill itself does the talking.
class _ProgressBar extends StatefulWidget {
  final double progress;
  final double height;
  const _ProgressBar({required this.progress, required this.height});

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  // Track the previous target so the width tween starts from the last
  // rendered value instead of snapping back to zero on each rebuild.
  double _from = 0;
  double _to = 0;

  @override
  void initState() {
    super.initState();
    _to = widget.progress.clamp(0.0, 1.0);
    _from = _to;
  }

  @override
  void didUpdateWidget(covariant _ProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.progress.clamp(0.0, 1.0);
    if (next != _to) {
      _from = _to;
      _to = next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    return Container(
      height: h,
      decoration: BoxDecoration(
        // Deeper track so the empty portion always reads as a visible groove
        // over bright loading art.
        color: Colors.black.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(h),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(h),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: _from, end: _to),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          builder: (context, value, _) {
            // Guarantee a small yellow lead even at zero progress — the bar
            // should never look "unstarted" while the game is doing work.
            final v = value.clamp(0.0, 1.0);
            final visible = v < 0.06 ? 0.06 : v;
            return Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: visible,
                child: _FillContent(height: h),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FillContent extends StatelessWidget {
  const _FillContent({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD84D), AppColors.gold, AppColors.goldDeep],
        ),
        borderRadius: BorderRadius.circular(height),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          heightFactor: 0.45,
          widthFactor: 1,
          child: Container(
            margin: EdgeInsets.symmetric(
              horizontal: height * 0.4,
              vertical: height * 0.12,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(height),
            ),
          ),
        ),
      ),
    );
  }
}
