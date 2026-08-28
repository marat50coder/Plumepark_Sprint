import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../yard/sprites.dart';
import '../yard/chirps.dart';
import '../yard/roster.dart';
import '../yard/coop_book.dart';
import '../yard/tint.dart';
import '../yard/chips.dart';
import '../lane/loop.dart';
import '../lane/brush.dart';

class DashLane extends StatefulWidget {
  const DashLane({super.key});

  @override
  State<DashLane> createState() => _DashLaneState();
}

class _DashLaneState extends State<DashLane>
    with SingleTickerProviderStateMixin {
  final store = CoopBook.shared;
  final bank = SpriteCache.shared;

  late LaneLoop engine;
  ui.Image? _bg;
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0); // drives the canvas
  final ValueNotifier<int> _hudTick = ValueNotifier(0); // throttled HUD updates
  final ValueNotifier<bool> _hintOn = ValueNotifier(true);
  final ValueNotifier<LanePhase> _uiState = ValueNotifier(LanePhase.live);

  Duration _last = Duration.zero;
  int _lastHudMs = 0;
  bool _started = false;

  // Joystick state (screen coordinates). Driven by notifiers so dragging
  // never triggers a full-screen setState (which caused in-game jank).
  final ValueNotifier<bool> _joyOn = ValueNotifier(false);
  final ValueNotifier<Offset> _joyKnob = ValueNotifier(Offset.zero);
  Offset _joyOrigin = Offset.zero;
  static const double _joyRadius = 62;

  @override
  void initState() {
    super.initState();
    engine = LaneLoop(chicken: kChickens[store.selectedChicken])
      ..onCue = _onCue;
    _loadBackground();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadBackground() async {
    final loc = kLocations[store.selectedLocation];
    final img = await bank.background(loc.asset);
    if (mounted) setState(() => _bg = img);
  }

  void _onCue(LaneCue cue) {
    switch (cue) {
      case LaneCue.yolk:
        Chirps.shared.play(Chirp.egg, volume: 0.7);
      case LaneCue.rareYolk:
        Chirps.shared.play(Chirp.rareEgg, volume: 0.85);
      case LaneCue.seed:
        Chirps.shared.play(Chirp.coin, volume: 0.5);
      case LaneCue.turbo:
        Chirps.shared.play(Chirp.turbo);
      case LaneCue.magnet:
        Chirps.shared.play(Chirp.magnet);
      case LaneCue.shield:
        Chirps.shared.play(Chirp.shield);
      case LaneCue.amp:
        Chirps.shared.play(Chirp.power);
      case LaneCue.alarm:
        Chirps.shared.play(Chirp.alert, volume: 0.6);
      case LaneCue.arrive:
        Chirps.shared.play(Chirp.spawn, volume: 0.35);
      case LaneCue.fall:
        Chirps.shared.play(Chirp.defeat);
      case LaneCue.peak:
        Chirps.shared.play(Chirp.record);
    }
  }

  void _onTick(Duration elapsed) {
    if (!_started) return; // wait until viewport is known and start() ran
    if (_last == Duration.zero) {
      _last = elapsed;
      return;
    }
    double dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt > 0.05) dt = 0.05; // clamp large frame gaps
    // While paused / game over, freeze the canvas + HUD entirely: no repaint,
    // no continuous full-screen backdrop blur (that was crashing on resume).
    if (engine.state == LanePhase.live) {
      engine.update(dt);
      _frame.value++;
      final ms = elapsed.inMilliseconds;
      if (ms - _lastHudMs >= 100) {
        _lastHudMs = ms;
        _hudTick.value++;
      }
    }
    if (_uiState.value != engine.state) _uiState.value = engine.state;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _hudTick.dispose();
    _hintOn.dispose();
    _uiState.dispose();
    _joyOn.dispose();
    _joyKnob.dispose();
    super.dispose();
  }

  // ---- Input ----
  void _panStart(DragStartDetails d) {
    if (engine.state != LanePhase.live) return;
    _joyOrigin = d.localPosition;
    _joyKnob.value = d.localPosition;
    _joyOn.value = true;
    if (_hintOn.value) _hintOn.value = false;
  }

  void _panUpdate(DragUpdateDetails d) {
    if (!_joyOn.value) return;
    var delta = d.localPosition - _joyOrigin;
    if (delta.distance > _joyRadius) {
      delta = delta / delta.distance * _joyRadius;
    }
    _joyKnob.value = _joyOrigin + delta;
    engine.setInput(delta / _joyRadius);
  }

  void _panEnd(_) {
    _joyOn.value = false;
    engine.setInput(Offset.zero);
  }

  void _restart() {
    final e = LaneLoop(chicken: kChickens[store.selectedChicken])
      ..onCue = _onCue
      ..viewport = engine.viewport;
    e.start();
    _hintOn.value = true;
    _joyOn.value = false;
    _uiState.value = LanePhase.live;
    setState(() {
      engine = e;
      _last = Duration.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_bg == null) {
      return const Scaffold(
        backgroundColor: YardTint.greenDeep,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          engine.viewport = Size(constraints.maxWidth, constraints.maxHeight);
          if (!_started) {
            _started = true;
            engine.start();
          }
          return Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: LaneBrush(engine, _bg!, bank, repaint: _frame),
                    isComplex: true,
                    willChange: true,
                    size: Size.infinite,
                  ),
                ),
              ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: _panStart,
                  onPanUpdate: _panUpdate,
                  onPanEnd: _panEnd,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _joyOn,
                builder: (_, on, _) =>
                    on ? _joystick() : const SizedBox.shrink(),
              ),
              SafeArea(child: _hud()),
              ValueListenableBuilder<bool>(
                valueListenable: _hintOn,
                builder: (_, show, _) =>
                    show ? _hint() : const SizedBox.shrink(),
              ),
              ValueListenableBuilder<LanePhase>(
                valueListenable: _uiState,
                builder: (_, state, _) {
                  if (state == LanePhase.done) return _gameOver();
                  if (state == LanePhase.rest) return _paused();
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _hud() {
    return AnimatedBuilder(
      animation: _hudTick,
      builder: (_, _) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _statChip(Icons.timer_rounded, _fmtTime(engine.time)),
                  const SizedBox(width: 10),
                  _statChip(Icons.star_rounded, '${engine.score}',
                      color: YardTint.gold),
                  const SizedBox(width: 10),
                  _statChip(Icons.egg_rounded, '${engine.eggCount}'),
                  const Spacer(),
                  _statChip(Icons.eco, '${engine.coinsEarned}',
                      color: YardTint.goldDeep),
                  const SizedBox(width: 10),
                  RoundGlyph(
                    icon: Icons.pause_rounded,
                    size: 44,
                    onTap: () {
                      engine.state = LanePhase.rest;
                      engine.setInput(Offset.zero);
                      _joyOn.value = false;
                      _uiState.value = LanePhase.rest;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _powerBar(),
            ],
          ),
        );
      },
    );
  }

  Widget _powerBar() {
    final entries = engine.activePowers.entries.toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      children: entries.map((e) {
        final def = kPowers.firstWhere((p) => p.type == e.key);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: def.color.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RawImage(image: bank.powers[def.sprite], width: 20, height: 20),
              const SizedBox(width: 6),
              Text('${e.value.ceil()}s',
                  style: const TextStyle(
                      fontFamily: 'Baloo2',
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontSize: 13)),
            ],
          ),
        );
      }).toList(),
    );
  }

  // Lightweight (blur-free) chip; the HUD rebuilds every frame so we avoid
  // BackdropFilter here for performance.
  Widget _statChip(IconData icon, String text, {Color color = YardTint.ink}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(text,
              style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: YardTint.ink)),
        ],
      ),
    );
  }

  Widget _joystick() {
    return Positioned(
      left: _joyOrigin.dx - _joyRadius,
      top: _joyOrigin.dy - _joyRadius,
      child: IgnorePointer(
        child: SizedBox(
          width: _joyRadius * 2,
          height: _joyRadius * 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: _joyRadius * 2,
                height: _joyRadius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5), width: 2),
                ),
              ),
              Positioned.fill(
                child: ValueListenableBuilder<Offset>(
                  valueListenable: _joyKnob,
                  builder: (_, knob, _) {
                    final k = knob - _joyOrigin;
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Transform.translate(
                        offset: Offset(
                            k.dx + _joyRadius - 26, k.dy + _joyRadius - 26),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                                colors: [Colors.white, Color(0xFFEFE7D5)]),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hint() {
    return const Positioned(
      bottom: 26,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: Text(
            'Drag anywhere to run  •  collect eggs  •  dodge pursuers',
            style: TextStyle(
              fontFamily: 'Quicksand',
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paused() {
    return _overlay(
      title: 'Paused',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressPill(
              onTap: () {
                _last = Duration.zero;
                engine.state = LanePhase.live;
                _uiState.value = LanePhase.live;
              },
              child: const Text('Resume'),
            ),
            const SizedBox(width: 14),
            PressPill(
              colors: const [Colors.white, Color(0xFFF0E8D6)],
              onTap: () => Navigator.of(context).pop(),
              child: const Text('Menu',
                  style: TextStyle(
                      fontFamily: 'Baloo2',
                      color: YardTint.ink,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _gameOver() {
    final best = store.highScore;
    final isRecord = engine.score >= best && engine.score > 0;
    return _overlay(
      title: isRecord ? 'New Record!' : 'Caught!',
      titleColor: isRecord ? YardTint.gold : YardTint.danger,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _resultStat('Score', '${engine.score}'),
            _resultStat('Eggs', '${engine.eggCount}'),
            _resultStat('Coins', '+${engine.coinsEarned}'),
            _resultStat('Best', '$best'),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressPill(
              onTap: _restart,
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.refresh_rounded),
                SizedBox(width: 6),
                Text('Retry'),
              ]),
            ),
            const SizedBox(width: 14),
            PressPill(
              colors: const [Colors.white, Color(0xFFF0E8D6)],
              onTap: () => Navigator.of(context).pop(),
              child: const Text('Menu',
                  style: TextStyle(
                      fontFamily: 'Baloo2',
                      color: YardTint.ink,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _resultStat(String label, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontFamily: 'Baloo2',
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  color: YardTint.ink)),
          Text(label, style: YardType.body.copyWith(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _overlay({
    required String title,
    Color titleColor = YardTint.ink,
    required List<Widget> children,
  }) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FrostCard(
                opacity: 0.92,
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontFamily: 'Baloo2',
                            fontWeight: FontWeight.w700,
                            fontSize: 32,
                            color: titleColor)),
                    const SizedBox(height: 18),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _fmtTime(double t) {
    final s = t.floor();
    final m = s ~/ 60;
    final sec = s % 60;
    return '$m:${sec.toString().padLeft(2, '0')}';
  }
}
