import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../infra/reach_scout.dart';

const String _bgHorizontal =
    'assets/Plumepark_Sprint_additional_assets/Horizontal_Nowifi_Screen.webp';
const String _bgVertical =
    'assets/Plumepark_Sprint_additional_assets/Vertical_Nowifi_Screen.webp';

const Color _accentBase = Color(0xFFFFD84D);
const Color _accentDeep = Color(0xFFF2A400);
const Color _accentBorder = Color(0xFF14361E);

/// Offline screen. Retry re-runs the whole pipeline by pushing a fresh
/// [retryBuilder] widget using THIS page's own (mounted) context — never a
/// captured parent context, which would be defunct after pushReplacement.
class NoSignalScreen extends StatefulWidget {
  const NoSignalScreen({
    super.key,
    required this.scout,
    required this.retryBuilder,
  });

  final ReachScout scout;
  final WidgetBuilder retryBuilder;

  @override
  State<NoSignalScreen> createState() => _NoSignalScreenState();
}

enum _RetryPhase { idle, checking, stillOffline }

class _NoSignalScreenState extends State<NoSignalScreen> {
  _RetryPhase _phase = _RetryPhase.idle;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Allow landscape so the artwork rotates (the splash locks portrait right
    // before routing here).
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _retry() async {
    if (_phase == _RetryPhase.checking) return;
    HapticFeedback.lightImpact();
    setState(() => _phase = _RetryPhase.checking);

    final online = await _probeOnce();
    if (!mounted) return;

    if (online) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: widget.retryBuilder),
      );
      return;
    }
    setState(() => _phase = _RetryPhase.stillOffline);
  }

  Future<bool> _probeOnce() async {
    try {
      return await widget.scout.canReachNetwork();
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final layout = _OfflineLayout.of(media);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            layout.background,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          Align(
            alignment: layout.buttonAlign,
            child: _RetryStack(
              layout: layout,
              phase: _phase,
              onTap: _retry,
            ),
          ),
        ],
      ),
    );
  }
}

class _RetryStack extends StatelessWidget {
  const _RetryStack({
    required this.layout,
    required this.phase,
    required this.onTap,
  });

  final _OfflineLayout layout;
  final _RetryPhase phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showStatus = phase == _RetryPhase.stillOffline;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _RetryButton(
          width: layout.buttonWidth,
          height: layout.buttonHeight,
          busy: phase == _RetryPhase.checking,
          onTap: onTap,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: showStatus
              ? const _OfflineHint()
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _OfflineHint extends StatelessWidget {
  const _OfflineHint();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 12),
      child: Text(
        'No connection yet',
        style: TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          shadows: <Shadow>[Shadow(color: Colors.black, blurRadius: 5)],
        ),
      ),
    );
  }
}

class _OfflineLayout {
  const _OfflineLayout({
    required this.landscape,
    required this.background,
    required this.buttonWidth,
    required this.buttonHeight,
    required this.buttonAlign,
  });

  factory _OfflineLayout.of(MediaQueryData media) {
    final landscape = media.orientation == Orientation.landscape;
    final width = landscape
        ? (media.size.width * 0.40).clamp(300.0, 520.0)
        : (media.size.width * 0.66).clamp(260.0, 420.0);
    final height = landscape ? 70.0 : 74.0;
    return _OfflineLayout(
      landscape: landscape,
      background: landscape ? _bgHorizontal : _bgVertical,
      buttonWidth: width,
      buttonHeight: height,
      // Landscape: no safe-area, buttons centred horizontally (avoids the
      // notch offset that shifts the horizontal centre). Portrait: keep a
      // little room above the home indicator.
      buttonAlign:
          landscape ? const Alignment(0, 0.82) : const Alignment(0, 0.80),
    );
  }

  final bool landscape;
  final String background;
  final double buttonWidth;
  final double buttonHeight;
  final Alignment buttonAlign;
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({
    required this.width,
    required this.height,
    required this.busy,
    required this.onTap,
  });

  final double width;
  final double height;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = 34.0;
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        colors: <Color>[_accentBase, _accentDeep],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      border: Border.all(color: _accentBorder, width: 3),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Colors.black45,
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ],
    );
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: decoration,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: busy ? null : onTap,
            child: Center(child: _label(busy)),
          ),
        ),
      ),
    );
  }

  Widget _label(bool busy) {
    if (busy) {
      return const SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(
          strokeWidth: 2.8,
          color: _accentBorder,
        ),
      );
    }
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.refresh_rounded, color: _accentBorder, size: 28),
        SizedBox(width: 10),
        Text(
          'Retry',
          style: TextStyle(
            color: _accentBorder,
            fontSize: 23,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}
