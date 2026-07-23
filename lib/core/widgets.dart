import 'dart:ui';
import 'package:flutter/material.dart';
import 'audio.dart';
import 'theme.dart';

/// Frosted glass card used for panels across the UI.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double opacity;
  final Color? tint;
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.opacity = 0.72,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? Colors.white).withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.4),
            boxShadow: const [
              BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 10)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Chunky tactile primary button with press animation + click sound.
class SquishButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final List<Color> colors;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool enabled;
  final bool pattern;
  const SquishButton({
    super.key,
    required this.child,
    required this.onTap,
    this.colors = const [AppColors.gold, AppColors.goldDeep],
    this.padding = const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
    this.radius = 22,
    this.enabled = true,
    this.pattern = true,
  });

  @override
  State<SquishButton> createState() => _SquishButtonState();
}

class _SquishButtonState extends State<SquishButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              Audio.instance.play(Sfx.click, volume: 0.7);
              widget.onTap();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: widget.colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(
                  color: widget.colors.last.withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: Stack(
                children: [
                  if (widget.pattern)
                    Positioned.fill(
                      child: CustomPaint(painter: _ChickenPattern()),
                    ),
                  Padding(
                    padding: widget.padding,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontFamily: 'Baloo2',
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                      child: IconTheme.merge(
                        data: const IconThemeData(color: Colors.white),
                        child: widget.child,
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
}

/// Small circular icon button (back, settings, close).
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final double size;
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppColors.ink,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    return SquishButton(
      onTap: onTap,
      colors: const [Colors.white, Color(0xFFF3ECDD)],
      padding: EdgeInsets.zero,
      radius: size,
      pattern: false,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, color: color, size: size * 0.5),
      ),
    );
  }
}

/// Coin balance pill with icon.
class CoinBadge extends StatelessWidget {
  final int amount;
  const CoinBadge({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFFFFD84D), AppColors.goldDeep]),
            ),
            child: const Icon(Icons.eco, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text('$amount',
              style: const TextStyle(
                fontFamily: 'Baloo2',
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: AppColors.ink,
              )),
        ],
      ),
    );
  }
}

/// Shared page scaffold: warm gradient background, a header with a back
/// button + title (+ optional trailing widget), and a body area.
class InfoScaffold extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget body;
  final Widget? trailing;
  const InfoScaffold({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kAppBackground),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    Icon(icon, color: AppColors.gold, size: 26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Baloo2',
                          fontWeight: FontWeight.w700,
                          fontSize: 24,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A titled progress bar used by achievements / daily tasks.
class ProgressRow extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  const ProgressRow({super.key, required this.value, this.color = AppColors.green});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 8,
        backgroundColor: AppColors.inkSoft.withValues(alpha: 0.18),
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

/// Raw sprite renderer for a decoded [ui.Image] using RawImage.
class SpriteImage extends StatelessWidget {
  final dynamic image; // ui.Image
  final double? width;
  final double? height;
  final BoxFit fit;
  const SpriteImage(this.image,
      {super.key, this.width, this.height, this.fit = BoxFit.contain});

  @override
  Widget build(BuildContext context) {
    return RawImage(image: image, width: width, height: height, fit: fit);
  }
}

/// Subtle chicken-themed motif (eggs + little footprints) tiled across the
/// inside of colored buttons to give the UI extra character behind the text.
class _ChickenPattern extends CustomPainter {
  static final Paint _p = Paint()..color = Colors.white.withValues(alpha: 0.09);

  @override
  void paint(Canvas canvas, Size size) {
    const step = 30.0;
    int row = 0;
    for (double y = -step; y < size.height + step; y += step) {
      final xOff = row.isEven ? 0.0 : step / 2;
      int col = 0;
      for (double x = -step; x < size.width + step; x += step) {
        canvas.save();
        canvas.translate(x + xOff, y);
        canvas.rotate(-0.32);
        if (((row + col) & 1) == 0) {
          // Egg.
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 9, height: 12),
            _p,
          );
        } else {
          // Tiny three-toed footprint.
          canvas.drawCircle(const Offset(0, -2), 2.1, _p);
          canvas.drawCircle(const Offset(-2.4, 2), 1.5, _p);
          canvas.drawCircle(const Offset(2.4, 2), 1.5, _p);
        }
        canvas.restore();
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
