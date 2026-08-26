import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/audio.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Welcome-bonus popup shown once per calendar day on the main menu. The
/// player advances along a fixed 7-day cycle: coming back tomorrow moves the
/// marker forward, skipping a day resets it to day 1.
class DailyBonusDialog extends StatefulWidget {
  const DailyBonusDialog({super.key});

  /// Convenience opener — awaits the pop and returns the awarded coins (or 0
  /// if the player dismissed the dialog without claiming).
  static Future<int> show(BuildContext context) async {
    final result = await showGeneralDialog<int>(
      context: context,
      barrierLabel: 'Daily bonus',
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => const DailyBonusDialog(),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0)
              .animate(curved), child: child),
        );
      },
    );
    return result ?? 0;
  }

  @override
  State<DailyBonusDialog> createState() => _DailyBonusDialogState();
}

class _DailyBonusDialogState extends State<DailyBonusDialog> {
  final store = GameStore.instance;
  bool _claimed = false;
  int _awarded = 0;

  Future<void> _handleClaim() async {
    if (_claimed) return;
    final reward = store.claimStreak();
    if (reward == 0) {
      // Already claimed on this device today — just close.
      if (mounted) Navigator.of(context).pop(0);
      return;
    }
    setState(() {
      _claimed = true;
      _awarded = reward;
    });
    Audio.instance.play(Sfx.mission);
    // Hold long enough for the confetti burst to peak and fade.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) Navigator.of(context).pop(reward);
  }

  @override
  Widget build(BuildContext context) {
    final currentDay = store.nextStreakDay;
    final rewards = GameStore.kStreakRewards;
    final media = MediaQuery.of(context);
    final landscape = media.orientation == Orientation.landscape;
    // Kill iOS safe-area padding inside the dialog (it would push the
    // Claim button off-screen in landscape) — the barrier already fills the
    // whole viewport.
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: Material(
        type: MaterialType.transparency,
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: landscape ? 40 : 22,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: landscape ? 620 : 460,
                maxHeight: media.size.height - 32,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  GlassPanel(
                    padding: EdgeInsets.fromLTRB(
                      landscape ? 20 : 22,
                      landscape ? 14 : 22,
                      landscape ? 20 : 22,
                      landscape ? 14 : 20,
                    ),
                    radius: 30,
                    opacity: 0.9,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _header(landscape: landscape),
                          SizedBox(height: landscape ? 10 : 16),
                          _StreakGrid(
                            rewards: rewards,
                            currentDay: currentDay,
                            claimed: _claimed,
                            landscape: landscape,
                          ),
                          SizedBox(height: landscape ? 12 : 18),
                          _footer(currentDay, rewards[currentDay - 1]),
                        ],
                      ),
                    ),
                  ),
                  // Confetti burst overlays the dialog when the reward is
                  // claimed. IgnorePointer keeps it purely decorative — taps
                  // still land on the Claim button underneath.
                  if (_claimed)
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: _ConfettiBurst(
                          duration: Duration(milliseconds: 1400),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header({required bool landscape}) {
    final iconSize = landscape ? 48.0 : 60.0;
    final titleSize = landscape ? 19.0 : 22.0;
    return Column(
      children: <Widget>[
        Container(
          width: iconSize,
          height: iconSize,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: <Color>[Color(0xFFFFD84D), AppColors.goldDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Color(0x33F5A623),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.card_giftcard_rounded,
            color: Colors.white,
            size: iconSize * 0.53,
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scaleXY(begin: 1, end: 1.06, duration: 1200.ms)
            .then()
            .scaleXY(begin: 1.06, end: 1, duration: 1200.ms),
        SizedBox(height: landscape ? 6 : 10),
        Text(
          _claimed ? 'Nice!' : 'Daily Bonus',
          style: AppText.heading.copyWith(fontSize: titleSize),
        ),
        const SizedBox(height: 4),
        Text(
          _claimed
              ? 'Come back tomorrow for a bigger reward.'
              : 'Return every day — the streak grows richer.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(fontSize: 13, color: AppColors.inkSoft),
        ),
      ],
    );
  }

  Widget _footer(int day, int reward) {
    if (_claimed) {
      return _AwardedBanner(coins: _awarded);
    }
    return SquishButton(
      onTap: _handleClaim,
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
      radius: 26,
      colors: const <Color>[Color(0xFF9BE07A), AppColors.greenDeep],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.check_circle_outline_rounded, size: 22),
          const SizedBox(width: 8),
          Text('Claim Day $day  +$reward'),
        ],
      ),
    );
  }
}

class _StreakGrid extends StatelessWidget {
  const _StreakGrid({
    required this.rewards,
    required this.currentDay,
    required this.claimed,
    required this.landscape,
  });

  final List<int> rewards;
  final int currentDay;
  final bool claimed;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    // Landscape: single row so the Claim button stays visible on short
    // viewports. Portrait: 4 + 3 grid keeps the slots big and readable.
    if (landscape) {
      return _row(rewards, offset: 0, gap: 6);
    }
    final first = rewards.sublist(0, 4);
    final second = rewards.sublist(4);
    return Column(
      children: <Widget>[
        _row(first, offset: 0, gap: 8),
        const SizedBox(height: 8),
        _row(second, offset: 4, gap: 8),
      ],
    );
  }

  Widget _row(List<int> slice, {required int offset, required double gap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (var i = 0; i < slice.length; i++) ...<Widget>[
          Expanded(
            child: _StreakSlot(
              day: offset + i + 1,
              coins: slice[i],
              state: _stateFor(offset + i + 1),
              compact: landscape,
            ),
          ),
          if (i != slice.length - 1) SizedBox(width: gap),
        ],
      ],
    );
  }

  _SlotState _stateFor(int day) {
    if (day < currentDay) return _SlotState.past;
    if (day == currentDay) {
      return claimed ? _SlotState.past : _SlotState.today;
    }
    return _SlotState.future;
  }
}

enum _SlotState { past, today, future }

class _StreakSlot extends StatelessWidget {
  const _StreakSlot({
    required this.day,
    required this.coins,
    required this.state,
    this.compact = false,
  });

  final int day;
  final int coins;
  final _SlotState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final gradient = _gradient();
    final border = _border();
    final content = Container(
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        gradient: gradient,
        border: Border.all(color: border, width: state == _SlotState.today ? 2 : 1),
        boxShadow: state == _SlotState.today
            ? const <BoxShadow>[
                BoxShadow(
                  color: Color(0x55F5A623),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Day $day',
            style: TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w800,
              fontSize: compact ? 11 : 12,
              color: _titleInk(),
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          _coinBadge(),
          SizedBox(height: compact ? 2 : 4),
          Text(
            '+$coins',
            style: TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w900,
              fontSize: compact ? 12 : 14,
              color: _valueInk(),
            ),
          ),
        ],
      ),
    );

    if (state != _SlotState.today) return content;
    return content
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(begin: 1, end: 1.05, duration: 900.ms, curve: Curves.easeInOut);
  }

  Widget _coinBadge() {
    switch (state) {
      case _SlotState.past:
        return const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: AppColors.greenDeep,
        );
      case _SlotState.today:
      case _SlotState.future:
        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: state == _SlotState.today
                  ? const <Color>[Color(0xFFFFD84D), AppColors.goldDeep]
                  : <Color>[Colors.white.withValues(alpha: 0.7),
                             const Color(0xFFE9DFC8)],
            ),
          ),
          child: Icon(
            Icons.eco,
            size: 12,
            color: state == _SlotState.today
                ? Colors.white
                : AppColors.inkSoft.withValues(alpha: 0.7),
          ),
        );
    }
  }

  LinearGradient _gradient() {
    switch (state) {
      case _SlotState.past:
        return const LinearGradient(
          colors: <Color>[Color(0xFFDFF3D0), Color(0xFFC7E4A6)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case _SlotState.today:
        return const LinearGradient(
          colors: <Color>[Color(0xFFFFF3C7), Color(0xFFFFE28A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
      case _SlotState.future:
        return LinearGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.55),
            const Color(0xFFF3ECDD).withValues(alpha: 0.7),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        );
    }
  }

  Color _border() {
    switch (state) {
      case _SlotState.past:
        return AppColors.greenDeep.withValues(alpha: 0.35);
      case _SlotState.today:
        return AppColors.goldDeep;
      case _SlotState.future:
        return Colors.white.withValues(alpha: 0.7);
    }
  }

  Color _titleInk() {
    return state == _SlotState.future
        ? AppColors.inkSoft.withValues(alpha: 0.75)
        : AppColors.ink;
  }

  Color _valueInk() {
    switch (state) {
      case _SlotState.past:
        return AppColors.greenDeep;
      case _SlotState.today:
        return AppColors.goldDeep;
      case _SlotState.future:
        return AppColors.inkSoft;
    }
  }
}

class _AwardedBanner extends StatelessWidget {
  const _AwardedBanner({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF9BE07A), AppColors.greenDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x448BC34A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Text(
            '+$coins coins collected',
            style: const TextStyle(
              fontFamily: 'Baloo2',
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms).scale(
        begin: const Offset(0.9, 0.9), end: const Offset(1, 1),
        curve: Curves.easeOutBack);
  }
}

// ─────────────────────────────────────────────────────────────────
// Confetti burst.
//
// Lightweight, dependency-free celebration effect drawn with a single
// [CustomPaint] driven by one [AnimationController]. Particles emit from
// near the gift icon, follow a ballistic path (initial velocity + gravity)
// and fade out during the last quarter of the burst so the dialog
// dismisses cleanly. Same seed every time → stable, artist-friendly look
// without any per-frame randomness.
// ─────────────────────────────────────────────────────────────────

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({required this.duration});
  final Duration duration;

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  static const int _pieceCount = 36;

  static const List<Color> _palette = <Color>[
    Color(0xFFF5A623), // gold
    Color(0xFFFFD84D), // light gold
    AppColors.green,
    Color(0xFF9BE07A), // light green
    AppColors.cyan,
    Color(0xFFE0552B), // coral
    Colors.white,
  ];

  late final AnimationController _controller;
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
    _pieces = _spawnPieces();
  }

  List<_ConfettiPiece> _spawnPieces() {
    // Fixed seed keeps the burst visually consistent every time.
    final rand = math.Random(1729);
    return List<_ConfettiPiece>.generate(_pieceCount, (_) {
      // Upward fan, ±63° from straight up.
      final angle = -math.pi / 2 + (rand.nextDouble() - 0.5) * 2.2;
      final speed = 240 + rand.nextDouble() * 220;
      return _ConfettiPiece(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        startDx: (rand.nextDouble() - 0.5) * 44,
        color: _palette[rand.nextInt(_palette.length)],
        spin: (rand.nextDouble() - 0.5) * 8,
        shape: rand.nextInt(3),
        size: 6 + rand.nextDouble() * 6,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => CustomPaint(
        painter: _ConfettiPainter(
          pieces: _pieces,
          progress: _controller.value,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _ConfettiPiece {
  const _ConfettiPiece({
    required this.vx,
    required this.vy,
    required this.startDx,
    required this.color,
    required this.spin,
    required this.shape,
    required this.size,
  });

  final double vx;
  final double vy;
  final double startDx;
  final Color color;
  final double spin; // rotations per burst
  final int shape; // 0 rect, 1 circle, 2 triangle
  final double size;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.pieces, required this.progress});

  final List<_ConfettiPiece> pieces;
  final double progress;

  // Tuned so pieces spread outward across the panel then settle down before
  // the dialog auto-dismisses — no confetti should still be soaring when
  // the pop() lands.
  static const double _gravity = 850;
  static const double _timeScale = 0.65;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final origin = Offset(size.width / 2, size.height * 0.22);
    final fade = progress < 0.75
        ? 1.0
        : (1 - (progress - 0.75) / 0.25).clamp(0.0, 1.0);
    final t = progress * _timeScale;
    final paint = Paint();

    for (final p in pieces) {
      final x = origin.dx + p.startDx + p.vx * t;
      final y = origin.dy + p.vy * t + 0.5 * _gravity * t * t;
      paint.color = p.color.withValues(alpha: fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * progress * math.pi);
      switch (p.shape) {
        case 0:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            paint,
          );
        case 1:
          canvas.drawCircle(Offset.zero, p.size * 0.35, paint);
        default:
          final path = Path()
            ..moveTo(0, -p.size * 0.55)
            ..lineTo(p.size * 0.4, p.size * 0.45)
            ..lineTo(-p.size * 0.4, p.size * 0.45)
            ..close();
          canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
