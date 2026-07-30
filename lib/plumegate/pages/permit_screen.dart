import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/plume_gate_config.dart';
import '../infra/lane_vault.dart';
import '../infra/pulse_relay.dart';

const String _bgHorizontal =
    'assets/Plumepark_Sprint_additional_assets/Horizontal_Notifications_Screen.webp';
const String _bgVertical =
    'assets/Plumepark_Sprint_additional_assets/Vertical_Notifications_Screen.webp';

const Color _primaryFill = Color(0xFF7ED957);
const Color _primaryDeep = Color(0xFF2E9E4F);
const Color _secondaryFill = Color(0xFFFFC24B);
const Color _secondaryDeep = Color(0xFFE08A1E);
const Color _outline = Color(0xFF163B21);
const Color _labelInk = Color(0xFF10321C);

/// Push opt-in promo, shown before the WebView on first entry into gray mode.
class PermitScreen extends StatefulWidget {
  const PermitScreen({
    super.key,
    required this.vault,
    required this.pulse,
    required this.nextBuilder,
    this.onTokenReady,
  });

  final LaneVault vault;
  final PulseRelay pulse;
  final WidgetBuilder nextBuilder;
  final Future<void> Function(String token)? onTokenReady;

  @override
  State<PermitScreen> createState() => _PermitScreenState();
}

class _PermitScreenState extends State<PermitScreen> {
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _pinChrome();
  }

  void _pinChrome() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // The splash locks portrait before routing here; re-enable landscape so
    // the promo rotates with the device (matches the WebView).
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _accept() => _guard(() async {
        final granted = await widget.pulse.askPermission();
        final token = widget.pulse.token;
        if (granted && token != null && token.isNotEmpty) {
          await widget.onTokenReady?.call(token);
        }
        if (!granted) await _snooze();
      });

  Future<void> _skip() => _guard(_snooze);

  Future<void> _guard(Future<void> Function() action) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
    } finally {
      _advance();
    }
  }

  Future<void> _snooze() {
    final untilSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        PlumeGateConfig.pushSnoozeSeconds;
    return widget.vault.snoozePushInvite(untilSeconds);
  }

  void _advance() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.nextBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final layout = _PermitLayout.of(media);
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
            alignment: layout.buttonsAlign,
            child: _ButtonStack(
              layout: layout,
              busy: _working,
              onAccept: _accept,
              onSkip: _skip,
            ),
          ),
        ],
      ),
    );
  }
}

class _ButtonStack extends StatelessWidget {
  const _ButtonStack({
    required this.layout,
    required this.busy,
    required this.onAccept,
    required this.onSkip,
  });

  final _PermitLayout layout;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _PermitButton(
          width: layout.buttonWidth,
          height: layout.acceptHeight,
          fontSize: layout.acceptFont,
          label: 'Allow',
          variant: _ButtonVariant.primary,
          busy: busy,
          onTap: onAccept,
        ),
        SizedBox(height: layout.gap),
        _PermitButton(
          width: layout.buttonWidth * 0.9,
          height: layout.skipHeight,
          fontSize: layout.skipFont,
          label: 'Not now',
          variant: _ButtonVariant.secondary,
          busy: false,
          onTap: onSkip,
        ),
      ],
    );
  }
}

class _PermitLayout {
  const _PermitLayout({
    required this.landscape,
    required this.background,
    required this.buttonWidth,
    required this.acceptHeight,
    required this.skipHeight,
    required this.acceptFont,
    required this.skipFont,
    required this.gap,
    required this.buttonsAlign,
  });

  factory _PermitLayout.of(MediaQueryData media) {
    final landscape = media.orientation == Orientation.landscape;
    final baseWidth = landscape
        ? (media.size.width * 0.42).clamp(320.0, 560.0)
        : (media.size.width * 0.80).clamp(280.0, 440.0);
    return _PermitLayout(
      landscape: landscape,
      background: landscape ? _bgHorizontal : _bgVertical,
      buttonWidth: baseWidth,
      acceptHeight: landscape ? 66.0 : 74.0,
      skipHeight: landscape ? 58.0 : 64.0,
      acceptFont: landscape ? 22.0 : 25.0,
      skipFont: landscape ? 20.0 : 22.0,
      gap: landscape ? 12.0 : 16.0,
      buttonsAlign:
          landscape ? const Alignment(0, 0.80) : const Alignment(0, 0.90),
    );
  }

  final bool landscape;
  final String background;
  final double buttonWidth;
  final double acceptHeight;
  final double skipHeight;
  final double acceptFont;
  final double skipFont;
  final double gap;
  final Alignment buttonsAlign;
}

enum _ButtonVariant { primary, secondary }

class _PermitButton extends StatelessWidget {
  const _PermitButton({
    required this.width,
    required this.height,
    required this.fontSize,
    required this.label,
    required this.variant,
    required this.busy,
    required this.onTap,
  });

  final double width;
  final double height;
  final double fontSize;
  final String label;
  final _ButtonVariant variant;
  final bool busy;
  final VoidCallback onTap;

  List<Color> get _gradient => switch (variant) {
        _ButtonVariant.primary => const <Color>[_primaryFill, _primaryDeep],
        _ButtonVariant.secondary =>
          const <Color>[_secondaryFill, _secondaryDeep],
      };

  @override
  Widget build(BuildContext context) {
    final radius = height / 2;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            colors: _gradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          border: Border.all(color: _outline, width: 3),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Colors.black45,
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: busy ? null : onTap,
            child: Center(child: _body()),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (busy) {
      return const SizedBox.square(
        dimension: 26,
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          color: _outline,
        ),
      );
    }
    return Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _labelInk,
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.6,
        height: 1.0,
      ),
    );
  }
}
