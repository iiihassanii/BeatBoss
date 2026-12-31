import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../shared/beatboss_motion.dart';

/// The same turntable is used in Settings and in live Now Playing.
/// Only the center label rotates: grooves and highlights stay fixed to the light.
class NowPlayingVinyl extends StatefulWidget {
  const NowPlayingVinyl(
      {super.key, required this.artwork, required this.playing});

  final Widget artwork;
  final bool playing;

  @override
  State<NowPlayingVinyl> createState() => _NowPlayingVinylState();
}

class _NowPlayingVinylState extends State<NowPlayingVinyl>
    with TickerProviderStateMixin {
  late final _rotation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  late final _arm = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 460));
  bool _animate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = !BeatBossMotion.reduce(context) && TickerMode.of(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant NowPlayingVinyl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _sync();
  }

  void _sync() {
    if (widget.playing && _animate) {
      if (!_rotation.isAnimating) _rotation.repeat();
    } else {
      _rotation.stop();
    }
    final target = widget.playing ? 1.0 : 0.0;
    if (_animate) {
      _arm.animateTo(target, curve: Curves.easeInOutCubic);
    } else {
      _arm.value = target;
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    _arm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FittedBox(
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: 350,
            child: Stack(children: [
              const Positioned.fill(
                  child:
                      RepaintBoundary(child: CustomPaint(painter: _Grooves()))),
              Positioned(
                left: 116,
                top: 116,
                width: 118,
                height: 118,
                child: ClipOval(
                    child: RotationTransition(
                  turns: _rotation,
                  child: RepaintBoundary(
                      child:
                          Transform.scale(scale: 1.43, child: widget.artwork)),
                )),
              ),
              Positioned.fill(
                  child: RepaintBoundary(
                child: AnimatedBuilder(
                    animation: _arm,
                    builder: (_, __) =>
                        CustomPaint(painter: _Tonearm(landing: _arm.value))),
              )),
            ]),
          ),
        ),
      );
}

/// Use a small amount of the album color so chrome stays readable in either mode.
RadialGradient vinylBackdrop(bool dark, Color? albumColor) {
  final tint = albumColor ?? const Color(0xffa6445c);
  return RadialGradient(
    center: const Alignment(0, -.35),
    radius: 1.0,
    stops: const [0, .57, 1],
    colors: dark
        ? [
            Color.lerp(const Color(0xff421526), tint, .25)!,
            Color.lerp(const Color(0xff21121f), tint, .11)!,
            const Color(0xff0f0a13),
          ]
        : [
            Color.lerp(const Color(0xfffff8f3), tint, .29)!,
            Color.lerp(const Color(0xfffff8f3), tint, .13)!,
            const Color(0xfffff8f3),
          ],
  );
}

class _Grooves extends CustomPainter {
  const _Grooves();
  @override
  void paint(Canvas c, Size size) {
    const center = Offset(175, 175);
    final glow = Rect.fromCircle(center: center, radius: 173);
    c.drawCircle(
        center,
        171,
        Paint()
          ..shader = const RadialGradient(
              colors: [Color(0xff200f16), Color(0xff190c13), Color(0xff662e40)],
              stops: [0, .91, 1]).createShader(glow));
    c.drawCircle(
        center,
        170,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0xff975567));
    c.drawCircle(center, 155, Paint()..color = const Color(0xff111016));
    final disc = Rect.fromCircle(center: center, radius: 155);
    c.drawCircle(
        center,
        155,
        Paint()
          ..shader =
              const SweepGradient(transform: GradientRotation(.3), colors: [
            Color(0xff0a090d),
            Color(0xff39353d),
            Color(0xff141217),
            Color(0xff09080b),
            Color(0xff302d33),
            Color(0xff0a090d)
          ], stops: [
            0,
            .17,
            .28,
            .53,
            .78,
            1
          ]).createShader(disc));
    for (var i = 0; i < 61; i++) {
      c.drawCircle(
          center,
          65 + 1.45 * i,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = i % 7 == 0 ? .89 : .34
            ..color = Colors.white.withValues(alpha: i % 7 == 0 ? .11 : .034));
    }
    c.drawCircle(center, 60, Paint()..color = const Color(0xff834053));
  }

  @override
  bool shouldRepaint(covariant _Grooves oldDelegate) => false;
}

class _Tonearm extends CustomPainter {
  const _Tonearm({required this.landing});
  final double landing;
  @override
  void paint(Canvas c, Size size) {
    const pivot = Offset(305, 58);
    final angle = lerpDouble(-.015, .48, landing)!;
    c.drawCircle(
        const Offset(175, 175),
        7,
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment(-.35, -.35),
                  colors: [Color(0xfffff0d2), Color(0xff957778)])
              .createShader(const Rect.fromLTWH(168, 168, 14, 14)));
    c.drawCircle(pivot, 31, Paint()..color = const Color(0xb137212c));
    c.drawCircle(
        pivot,
        31,
        Paint()
          ..color = const Color(0xff775360)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(angle);
    final stem = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -26, 8, 185), const Radius.circular(4));
    final shaft = const LinearGradient(
            colors: [Color(0xff987665), Color(0xfff8deb4), Color(0xffad8a75)])
        .createShader(const Rect.fromLTWH(-4, 0, 8, 160));
    c.drawRRect(stem, Paint()..shader = shaft);
    final weight = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10, -40, 20, 28), const Radius.circular(5));
    c.drawRRect(weight, Paint()..color = const Color(0xffddc1a6));
    final head = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8.5, 145, 17, 29), const Radius.circular(4));
    c.drawRRect(head.shift(const Offset(2.7, 3.6)),
        Paint()..color = const Color(0x73000000));
    c.drawRRect(head, Paint()..color = const Color(0xffead4b7));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-3, 169, 6, 7), const Radius.circular(1.5)),
        Paint()..color = const Color(0xffa4324b));
    c.restore();
    c.drawCircle(
        pivot,
        17,
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment(-.45, -.45),
                  colors: [Color(0xfff8dec2), Color(0xffb18e7d)])
              .createShader(const Rect.fromLTWH(288, 41, 34, 34)));
    c.drawCircle(pivot, 5.2, Paint()..color = const Color(0xffffe5c9));
  }

  @override
  bool shouldRepaint(covariant _Tonearm previous) =>
      landing != previous.landing;
}
