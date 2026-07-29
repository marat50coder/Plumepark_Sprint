import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/loading_screen.dart';
import '../core/gate_models.dart';
import '../lane_coordinator.dart';
import 'no_signal_screen.dart';
import 'permit_screen.dart';
import 'portal_view.dart';

/// Gray-flow splash: plays the loading art while [LaneCoordinator.decide] runs
/// the attribution → config pipeline, then routes to the WebView (gray) or the
/// native game (organic). This IS the first screen; on the organic path it
/// hands directly to the game's own [LoadingScreen] (which preloads game
/// assets) — no third splash.
class GateSplash extends StatefulWidget {
  const GateSplash({super.key, this.coordinator});

  final LaneCoordinator? coordinator;

  @override
  State<GateSplash> createState() => _GateSplashState();
}

class _GateSplashState extends State<GateSplash> {
  double _progress = 0;
  GateTarget? _target;
  bool _started = false;
  bool _navigating = false;
  late final DateTime _startTime;
  Timer? _hardDeadline;
  static const Duration _minSplash = Duration(milliseconds: 1400);

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    // Safety net: route even if a service hangs unexpectedly.
    _hardDeadline = Timer(const Duration(seconds: 20), () {
      if (mounted && !_navigating) {
        _target ??= const NativeLane();
        _maybeNavigate();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final coordinator = widget.coordinator;
    if (coordinator == null) {
      _target = const NativeLane();
      _progress = 1;
      _maybeNavigate();
      return;
    }
    try {
      _target = await coordinator.decide(
        onProgress: (value) {
          if (mounted) setState(() => _progress = value.clamp(0.0, 1.0));
        },
      );
    } catch (_) {
      _target = const NativeLane();
    }
    if (mounted) setState(() => _progress = 1);
    _maybeNavigate();
  }

  Future<void> _maybeNavigate() async {
    if (_navigating || _target == null) return;
    final elapsed = DateTime.now().difference(_startTime);
    if (elapsed < _minSplash) {
      await Future<void>.delayed(_minSplash - elapsed);
    }
    if (!mounted || _navigating) return;
    _navigating = true;
    _hardDeadline?.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    if (!mounted) return;
    _open(_target!);
  }

  void _open(GateTarget target) {
    final coordinator = widget.coordinator;

    // Organic / gate disabled → the native game (its own LoadingScreen
    // preloads game assets, then hands to the menu).
    if (target is NativeLane || coordinator == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoadingScreen()),
      );
      return;
    }

    if (target is OfflineLane) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => NoSignalScreen(
            scout: coordinator.scout,
            retryBuilder: (_) => GateSplash(coordinator: coordinator),
          ),
        ),
      );
      return;
    }

    if (target is PortalLane) {
      Widget portalBuilder(BuildContext _) => PortalView(
        url: target.url,
        coldLaunch: target.coldLaunch,
        vault: coordinator.vault,
        scout: coordinator.scout,
        pulse: coordinator.pulse,
        agent: coordinator.agent,
      );

      if (coordinator.vault.shouldShowPushInvite &&
          coordinator.pulse.enabled) {
        _openWithPossiblePermit(coordinator, portalBuilder);
      } else {
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute<void>(builder: portalBuilder));
      }
    }
  }

  Future<void> _openWithPossiblePermit(
    LaneCoordinator coordinator,
    WidgetBuilder portalBuilder,
  ) async {
    final canOffer = await coordinator.pulse.canOfferPermission();
    if (!mounted) return;
    if (canOffer) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PermitScreen(
            vault: coordinator.vault,
            pulse: coordinator.pulse,
            nextBuilder: portalBuilder,
          ),
        ),
      );
    } else {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: portalBuilder));
    }
  }

  @override
  void dispose() {
    _hardDeadline?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B2A16),
      body: OrientationBuilder(
        builder: (context, orientation) {
          final landscape = orientation == Orientation.landscape;
          final bg = landscape
              ? 'assets/Plumepark_Sprint_additional_assets/Horizontal_Loading_Screen.webp'
              : 'assets/Plumepark_Sprint_additional_assets/Vertical_Loading_Screen.webp';
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                bg,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF0B2A16)),
              ),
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
              Align(
                alignment: Alignment(0, landscape ? 0.90 : 0.80),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: landscape ? 28 : 40),
                  child: _SplashBar(
                    progress: _progress,
                    width: landscape
                        ? (MediaQuery.of(context).size.width * 0.42)
                            .clamp(220.0, 440.0)
                        : (MediaQuery.of(context).size.width * 0.72)
                            .clamp(220.0, 380.0),
                    height: landscape ? 16 : 22,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashBar extends StatelessWidget {
  const _SplashBar({
    required this.progress,
    required this.width,
    required this.height,
  });

  final double progress;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: width,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(height),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85), width: 2),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(height),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOut,
                  tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value <= 0 ? 0.001 : value,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFFFD84D),
                            Color(0xFFF2A400),
                            Color(0xFF2E9E4F),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
