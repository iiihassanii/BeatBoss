import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/models/player_design.dart';

RadialGradient playerSurfaceGradient(bool dark, Color accent) => RadialGradient(
  center: const Alignment(-.2, -.2),
  radius: 1.35,
  colors: [
    accent.withValues(alpha: dark ? .22 : .14),
    (dark ? Colors.black : Colors.white).withValues(alpha: .45),
  ],
);

/// Shared by the settings card and the expanded player. No audio dependencies.
class PlayerSleeve extends StatefulWidget {
  const PlayerSleeve({
    super.key,
    required this.design,
    required this.dark,
    required this.artwork,
    required this.playing,
  });

  final PlayerDesign design;
  final bool dark, playing;
  final Widget artwork;

  @override
  State<PlayerSleeve> createState() => _PlayerSleeveState();
}

class _PlayerSleeveState extends State<PlayerSleeve>
    with SingleTickerProviderStateMixin {
  late final turns = AnimationController(
      vsync: this, duration: const Duration(seconds: 4));

  @override
  void dispose() {
    turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tape = widget.design == PlayerDesign.cassette;
    final running = tape && widget.playing &&
        !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    if (running && !turns.isAnimating) turns.repeat();
    if (!running && turns.isAnimating) turns.stop();
    final ink = widget.dark ? Colors.white : Colors.black;
    if (!tape) {
      return Center(child: FractionallySizedBox(
        widthFactor: .62,
        heightFactor: .72,
        child: Center(child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ink.withValues(alpha: .25)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: ClipRRect(borderRadius: BorderRadius.circular(7), child: widget.artwork),
            ),
          ),
        )),
      ));
    }
    return Center(child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 340,
        height: 216,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _Shell(widget.dark))),
          Positioned(left: 28, top: 25, width: 60, height: 60,
            child: ClipRRect(borderRadius: BorderRadius.circular(4), child: widget.artwork)),
          for (final x in [82.0, 214.0])
            Positioned(left: x, top: 105, width: 44, height: 44,
              child: RotationTransition(turns: turns,
                child: const CustomPaint(painter: _Hub()))),
        ]),
      ),
    ));
  }
}

class _Shell extends CustomPainter {
  const _Shell(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    void panel(double x, double y, double w, double h, double radius, Color color) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius)), paint..color = color);
    }
    const black = Color(0xff19191e);
    const label = Color(0xffffecd2);
    panel(0, 0, 340, 216, 17, dark ? const Color(0xff77767e) : black);
    panel(2, 2, 336, 212, 15, const Color(0xff35343d));
    panel(16, 14, 308, 149, 10, label);
    for (final (i, color) in const [
      Color(0xffec6050), Color(0xfff7a143), Color(0xffefc769), Color(0xff328983)
    ].indexed) {
      panel(100, 26 + i * 15.0, 207, 12, 2, color);
    }
    panel(16, 97, 308, 59, 0, const Color(0xffd35242));
    panel(68, 96, 204, 62, 31, black);
    panel(139, 114, 62, 26, 4, const Color(0xff66646a));
    for (var i = 0; i < 9; i++) {
      panel(145 + i * 6.0, 120, 2, i.isEven ? 13 : 7, 1, label);
    }
    canvas.drawPath(Path()..moveTo(45, 212)..lineTo(60, 174)
      ..lineTo(280, 174)..lineTo(295, 212)..close(), paint..color = black);
    for (final x in [80.0, 116.0, 224.0, 260.0]) {
      canvas.drawCircle(Offset(x, 194), 7, paint..color = const Color(0xff46444b));
    }
    for (final x in [10.0, 330.0]) {
      for (final y in [10.0, 206.0]) {
        canvas.drawCircle(Offset(x, y), 3, paint..color = const Color(0xffaba7ac));
      }
    }
  }

  @override
  bool shouldRepaint(_Shell old) => dark != old.dark;
}

class _Hub extends CustomPainter {
  const _Hub();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xffffefda);
    canvas.save();
    canvas.translate(22, 22);
    canvas.drawCircle(Offset.zero, 21, paint);
    canvas.drawCircle(Offset.zero, 15, paint..color = const Color(0xff17151c));
    paint.color = const Color(0xffffefda);
    for (var i = 0; i < 6; i++) {
      canvas.drawRect(const Rect.fromLTWH(-3, -16, 6, 7), paint);
      canvas.rotate(math.pi / 3);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Hub old) => false;
}
