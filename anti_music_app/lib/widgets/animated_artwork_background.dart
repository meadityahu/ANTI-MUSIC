// ANTI MUSIC — Cross-platform Navidrome/OpenSubsonic music client
// Licensed under the Mozilla Public License 2.0.
// See LICENSE file in the project root for full license information.

import 'dart:math';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

class AnimatedArtworkBackground extends StatefulWidget {
  final List<Color> palette;
  final bool animate;
  final Widget child;

  const AnimatedArtworkBackground({
    super.key,
    required this.palette,
    this.animate = true,
    required this.child,
  });

  @override
  State<AnimatedArtworkBackground> createState() =>
      _AnimatedArtworkBackgroundState();
}

class _AnimatedArtworkBackgroundState extends State<AnimatedArtworkBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedArtworkBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c0 = widget.palette.isNotEmpty
        ? widget.palette[0]
        : const Color(0xFFFA2D48);
    final c1 = widget.palette.length > 1
        ? widget.palette[1]
        : const Color(0xFF7C3AED);
    final c2 = widget.palette.length > 2
        ? widget.palette[2]
        : const Color(0xFF0F172A);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value * 2 * pi;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF09090D)),
            Positioned.fill(
              child: CustomPaint(
                painter: _AmbientOrbsPainter(
                  t: widget.animate ? t : 0.4,
                  colors: [c0, c1, c2],
                ),
              ),
            ),
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 72, sigmaY: 72),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.42),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _AmbientOrbsPainter extends CustomPainter {
  final double t;
  final List<Color> colors;

  const _AmbientOrbsPainter({required this.t, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final orbs = [
      (
        center: Offset(
          w * (0.25 + 0.16 * sin(t)),
          h * (0.22 + 0.12 * cos(t * 0.9)),
        ),
        radius: max(w, h) * 0.52,
        color: colors[0].withValues(alpha: 0.65),
      ),
      (
        center: Offset(
          w * (0.78 + 0.14 * cos(t * 0.8)),
          h * (0.34 + 0.16 * sin(t * 1.1)),
        ),
        radius: max(w, h) * 0.48,
        color: colors[1].withValues(alpha: 0.60),
      ),
      (
        center: Offset(
          w * (0.50 + 0.18 * sin(t * 0.7 + 1.2)),
          h * (0.82 + 0.10 * cos(t)),
        ),
        radius: max(w, h) * 0.55,
        color: colors[2].withValues(alpha: 0.85),
      ),
    ];

    for (final orb in orbs) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [orb.color, orb.color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: orb.center, radius: orb.radius));
      canvas.drawCircle(orb.center, orb.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientOrbsPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.colors != colors;
}
