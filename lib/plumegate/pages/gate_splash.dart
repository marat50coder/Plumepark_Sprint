import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/loading_screen.dart';
import '../core/gate_models.dart';
import '../lane_coordinator.dart';
import 'no_signal_screen.dart';
import 'permit_screen.dart';
import 'portal_view.dart';

const String _bgHorizontal =
    'assets/Plumepark_Sprint_additional_assets/Horizontal_Loading_Screen.webp';
const String _bgVertical =
    'assets/Plumepark_Sprint_additional_assets/Vertical_Loading_Screen.webp';

const Color _splashBackdrop = Color(0xFF0B2A16);
const Color _barFillTop = Color(0xFFFFD84D);
const Color _barFillMid = Color(0xFFF2A400);
const Color _barFillEnd = Color(0xFF2E9E4F);

const Duration _minVisibleSplash = Duration(milliseconds: 1400);
const Duration _handoffPause = Duration(milliseconds: 40);
const Duration _hardDeadline = Duration(seconds: 20);

/// Gray-flow splash: plays the loading art while [LaneCoordinator.decide]
/// runs the attribution → config pipeline, then routes to the WebView (gray)
/// or the native game (organic). This IS the first screen; on the organic
/// path it hands directly to the game's own [LoadingScreen] (which preloads
/// game assets) — no third splash.
class GateSplash extends StatefulWidget {
  const GateSplash({super.key, this.coordinator});

  final LaneCoordinator? coordinator;

  @override
  State<GateSplash> createState() => _GateSplashState();
}

class _GateSplashState extends State<GateSplash> {
  double _progress = 0;
  GateTarget? _target;
  bool _resolveKicked = false;
  bool _navigating = false;
  late final DateTime _startedAt;
  Timer? _hardDeadlineTimer;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _pinChrome();
    _armHardDeadline();
  }

  void _pinChrome() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _armHardDeadline() {
    _hardDeadlineTimer = Timer(_hardDeadline, () {
      if (!mounted || _navigating) return;
      _target ??= const NativeLane();
      unawaited(_maybeNavigate());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolveKicked) return;
    _resolveKicked = true;
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    final coordinator = widget.coordinator;
    if (coordinator == null) {
      _target = const NativeLane();
      _updateProgress(1);
      await _maybeNavigate();
      return;
    }

    try {
      _target = await coordinator.decide(
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value.clamp(0.0, 1.0));
        },
      );
    } catch (_) {
      _target = const NativeLane();
    }
    _updateProgress(1);
    await _maybeNavigate();
  }

  void _updateProgress(double value) {
    if (!mounted) return;
    setState(() => _progress = value);
  }

  Future<void> _maybeNavigate() async {
    final target = _target;
    if (_navigating || target == null) return;

    final elapsed = DateTime.now().difference(_startedAt);
    final remaining = _minVisibleSplash - elapsed;
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }

    if (!mounted || _navigating) return;
    _navigating = true;
    _hardDeadlineTimer?.cancel();

    await Future<void>.delayed(_handoffPause);
    if (!mounted) return;
    _openTarget(target);
  }

  void _openTarget(GateTarget target) {
    final coordinator = widget.coordinator;
    // Organic / gate disabled → the native game (its own LoadingScreen
    // preloads game assets, then hands to the menu).
    if (target is NativeLane || coordinator == null) {
      _replaceWith((_) => const LoadingScreen());
      return;
    }

    switch (target) {
      case OfflineLane():
        _replaceWith((_) => NoSignalScreen(
              scout: coordinator.scout,
              retryBuilder: (_) => GateSplash(coordinator: coordinator),
            ));
      case PortalLane portal:
        _openPortalOrPermit(coordinator, portal);
      case NativeLane():
        _replaceWith((_) => const LoadingScreen());
    }
  }

  void _openPortalOrPermit(LaneCoordinator coordinator, PortalLane portal) {
    Widget buildPortal(BuildContext _) => PortalView(
          url: portal.url,
          coldLaunch: portal.coldLaunch,
          vault: coordinator.vault,
          scout: coordinator.scout,
          pulse: coordinator.pulse,
          agent: coordinator.agent,
        );

    final wantsInvite =
        coordinator.vault.shouldShowPushInvite && coordinator.pulse.enabled;
    if (!wantsInvite) {
      _replaceWith(buildPortal);
      return;
    }
    unawaited(_maybeShowPermit(coordinator, buildPortal));
  }

  Future<void> _maybeShowPermit(
    LaneCoordinator coordinator,
    WidgetBuilder portalBuilder,
  ) async {
    final canOffer = await coordinator.pulse.canOfferPermission();
    if (!mounted) return;
    if (!canOffer) {
      _replaceWith(portalBuilder);
      return;
    }
    _replaceWith((_) => PermitScreen(
          vault: coordinator.vault,
          pulse: coordinator.pulse,
          nextBuilder: portalBuilder,
        ));
  }

  void _replaceWith(WidgetBuilder builder) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: builder),
    );
  }

  @override
  void dispose() {
    _hardDeadlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _splashBackdrop,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final landscape = orientation == Orientation.landscape;
          return _SplashScaffold(
            landscape: landscape,
            progress: _progress,
          );
        },
      ),
    );
  }
}

class _SplashScaffold extends StatelessWidget {
  const _SplashScaffold({
    required this.landscape,
    required this.progress,
  });

  final bool landscape;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final background = landscape ? _bgHorizontal : _bgVertical;
    final barWidth = landscape
        ? (media.size.width * 0.42).clamp(220.0, 440.0)
        : (media.size.width * 0.72).clamp(220.0, 380.0);
    final barHeight = landscape ? 16.0 : 22.0;
    final align = Alignment(0, landscape ? 0.90 : 0.80);
    final horizontalPadding = landscape ? 28.0 : 40.0;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Image.asset(
          background,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) =>
              const ColoredBox(color: _splashBackdrop),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.transparent,
                  Colors.black.withValues(
                    alpha: landscape ? 0.28 : 0.22,
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: align,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: _SplashBar(
              progress: progress,
              width: barWidth,
              height: barHeight,
            ),
          ),
        ),
      ],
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
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(height),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.85),
            width: 2,
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOut,
              tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
              builder: (context, value, _) => FractionallySizedBox(
                widthFactor: value <= 0 ? 0.001 : value,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        _barFillTop,
                        _barFillMid,
                        _barFillEnd,
                      ],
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
