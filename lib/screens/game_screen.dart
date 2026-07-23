import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/storage.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../game/engine.dart';
import '../game/painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final store = GameStore.instance;
  final bank = AssetBank.instance;

  late GameEngine engine;
  ui.Image? _bg;
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0); // drives the canvas
  final ValueNotifier<int> _hudTick = ValueNotifier(0); // throttled HUD updates
  final ValueNotifier<bool> _hintOn = ValueNotifier(true);
  final ValueNotifier<GameState> _uiState = ValueNotifier(GameState.running);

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
    engine = GameEngine(chicken: kChickens[store.selectedChicken])
      ..onEvent = _onEvent;
    _loadBackground();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadBackground() async {
    final loc = kLocations[store.selectedLocation];
    final img = await bank.background(loc.asset);
    if (mounted) setState(() => _bg = img);
  }

  void _onEvent(String e) {
    switch (e) {
      case 'egg':
        Audio.instance.play(Sfx.egg, volume: 0.7);
        break;
      case 'rareEgg':
        Audio.instance.play(Sfx.rareEgg, volume: 0.85);
        break;
      case 'coin':
        Audio.instance.play(Sfx.coin, volume: 0.5);
        break;
      case 'turbo':
        Audio.instance.play(Sfx.turbo);
        break;
      case 'magnet':
        Audio.instance.play(Sfx.magnet);
        break;
      case 'shield':
        Audio.instance.play(Sfx.shield);
        break;
      case 'power':
        Audio.instance.play(Sfx.power);
        break;
      case 'alert':
        Audio.instance.play(Sfx.alert, volume: 0.6);
        break;
      case 'spawn':
        Audio.instance.play(Sfx.spawn, volume: 0.35);
        break;
      case 'defeat':
        Audio.instance.play(Sfx.defeat);
        break;
      case 'record':
        Audio.instance.play(Sfx.record);
        break;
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
    if (engine.state == GameState.running) {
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
    if (engine.state != GameState.running) return;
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
    final e = GameEngine(chicken: kChickens[store.selectedChicken])
      ..onEvent = _onEvent
      ..viewport = engine.viewport;
    e.start();
    _hintOn.value = true;
    _joyOn.value = false;
    _uiState.value = GameState.running;
    setState(() {
      engine = e;
      _last = Duration.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_bg == null) {
      return const Scaffold(
        backgroundColor: AppColors.greenDeep,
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
                    painter: GamePainter(engine, _bg!, bank, repaint: _frame),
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
              ValueListenableBuilder<GameState>(
                valueListenable: _uiState,
                builder: (_, state, _) {
                  if (state == GameState.over) return _gameOver();
                  if (state == GameState.paused) return _paused();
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
                      color: AppColors.gold),
                  const SizedBox(width: 10),
                  _statChip(Icons.egg_rounded, '${engine.eggCount}'),
                  const Spacer(),
                  _statChip(Icons.eco, '${engine.coinsEarned}',
                      color: AppColors.goldDeep),
                  const SizedBox(width: 10),
                  CircleIconButton(
                    icon: Icons.pause_rounded,
                    size: 44,
                    onTap: () {
                      engine.state = GameState.paused;
                      engine.setInput(Offset.zero);
                      _joyOn.value = false;
                      _uiState.value = GameState.paused;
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
  Widget _statChip(IconData icon, String text, {Color color = AppColors.ink}) {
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
                  color: AppColors.ink)),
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
            SquishButton(
              onTap: () {
                _last = Duration.zero;
                engine.state = GameState.running;
                _uiState.value = GameState.running;
              },
              child: const Text('Resume'),
            ),
            const SizedBox(width: 14),
            SquishButton(
              colors: const [Colors.white, Color(0xFFF0E8D6)],
              onTap: () => Navigator.of(context).pop(),
              child: const Text('Menu',
                  style: TextStyle(
                      fontFamily: 'Baloo2',
                      color: AppColors.ink,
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
      titleColor: isRecord ? AppColors.gold : AppColors.danger,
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
            SquishButton(
              onTap: _restart,
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.refresh_rounded),
                SizedBox(width: 6),
                Text('Retry'),
              ]),
            ),
            const SizedBox(width: 14),
            SquishButton(
              colors: const [Colors.white, Color(0xFFF0E8D6)],
              onTap: () => Navigator.of(context).pop(),
              child: const Text('Menu',
                  style: TextStyle(
                      fontFamily: 'Baloo2',
                      color: AppColors.ink,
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
                  color: AppColors.ink)),
          Text(label, style: AppText.body.copyWith(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _overlay({
    required String title,
    Color titleColor = AppColors.ink,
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
              child: GlassPanel(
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
