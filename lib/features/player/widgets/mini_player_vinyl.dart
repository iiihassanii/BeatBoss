import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Mini-player artwork with stationary grooves and reflections, and a label
/// that spins at 33⅓ RPM only while the player is actually playing.
class MiniPlayerVinyl extends StatefulWidget {
  const MiniPlayerVinyl({
    super.key,
    required this.size,
    required this.playing,
    required this.label,
  });

  final double size;
  final bool playing;
  final Widget label;

  @override
  State<MiniPlayerVinyl> createState() => _MiniPlayerVinylState();
}

class _MiniPlayerVinylState extends State<MiniPlayerVinyl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turns = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.maybeOf(context);
    _reduceMotion = (media?.disableAnimations ?? false) ||
        (media?.accessibleNavigation ?? false);
    _syncRotation();
  }

  @override
  void didUpdateWidget(covariant MiniPlayerVinyl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _syncRotation();
  }

  void _syncRotation() {
    if (widget.playing && !_reduceMotion) {
      if (!_turns.isAnimating) _turns.repeat();
    } else if (_turns.isAnimating) {
      _turns.stop();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(child: CustomPaint(painter: _VinylGrooves())),
            SizedBox.square(
              dimension: widget.size * 0.54,
              child: ClipOval(
                child: RotationTransition(
                  turns: _turns,
                  child: RepaintBoundary(child: widget.label),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _VinylGlint()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VinylGrooves extends CustomPainter {
  const _VinylGrooves();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.5;
    final rect = Rect.fromCircle(center: c, radius: radius);
    canvas.drawCircle(c, radius, Paint()..color = const Color(0xFF111217));
    final grooves = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.48
      ..shader = const SweepGradient(
        transform: GradientRotation(-0.55),
        colors: [
          Color(0xFF171820),
          Color(0xFF7C8499),
          Color(0xFF21232C),
          Color(0xFF13141B),
          Color(0xFF747C92),
          Color(0xFF24252E),
          Color(0xFF171820),
        ],
        stops: [0, 0.13, 0.24, 0.45, 0.64, 0.77, 1],
      ).createShader(rect);
    for (var ring = 0; ring < 10; ring++) {
      canvas.drawCircle(c, radius * (0.55 + ring * 0.047), grooves);
    }
    canvas.drawCircle(
        c,
        radius - 0.35,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = const Color(0xFF626777));
  }

  @override
  bool shouldRepaint(covariant _VinylGrooves oldDelegate) => false;
}

class _VinylGlint extends CustomPainter {
  const _VinylGlint();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.5;
    final rect = Rect.fromCircle(center: c, radius: radius);
    canvas.drawCircle(
        c,
        radius * 0.98,
        Paint()
          ..shader = const SweepGradient(
            transform: GradientRotation(-math.pi / 5),
            colors: [
              Color(0x00CEDCFF),
              Color(0x38E7EFFF),
              Color(0x00CEDCFF),
              Color(0x00CEDCFF),
              Color(0x2AE9F3FF),
              Color(0x00CEDCFF),
              Color(0x00CEDCFF),
            ],
            stops: [0, 0.115, 0.23, 0.5, 0.615, 0.73, 1],
          ).createShader(rect));
    canvas.drawCircle(
        c, size.shortestSide * 0.045, Paint()..color = const Color(0xFF0A0B0E));
    canvas.drawCircle(
        c,
        size.shortestSide * 0.045,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5
          ..color = const Color(0xAAE8EDF8));
  }

  @override
  bool shouldRepaint(covariant _VinylGlint oldDelegate) => false;
}
