import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:waveforms_audio/waveforms_audio.dart';

/// A single bounded envelope and paint surface shared by the additional
/// visualizer families. The input is the player's post-DSP RMS (-42..0 dBFS).
class ReactiveScene extends StatefulWidget {
  const ReactiveScene({
    super.key,
    required this.style,
    required this.colors,
    required this.levels,
    required this.motion,
    required this.lightSurface,
  });

  static const styles = {'infinityTunnel', 'analogVu', 'galaxy', 'fluidMotion'};

  final String style;
  final List<Color> colors;
  final Stream<double>? levels;
  final AudioMotionPreset motion;
  final bool lightSurface;

  @override
  State<ReactiveScene> createState() => _ReactiveSceneState();
}

class _ReactiveSceneState extends State<ReactiveScene>
    with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier<(double, double)>((0.0, 0.0));
  late final Ticker _ticker = createTicker(_tick);
  StreamSubscription<double>? _subscription;
  double _target = 0;
  int _lastUs = 0;
  int _sampleUs = 0;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(ReactiveScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.levels != widget.levels) _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _ticker.stop();
    _frame.value = (0.0, 0.0);
    _target = 0;
    _subscription = widget.levels?.listen((sample) {
      _target = sample.isFinite ? sample.clamp(0.0, 1.0) : 0.0;
      if (!_ticker.isActive && _target > 0) {
        _lastUs = 0;
        _ticker.start();
      }
      _sampleUs = _lastUs;
    });
  }

  void _tick(Duration elapsed) {
    final us = elapsed.inMicroseconds;
    final delta = us - _lastUs;
    if (delta < 32000) return;
    _lastUs = us;
    final dt = math.min(0.08, delta / 1000000);
    if (us - _sampleUs > 180000) _target = 0;
    final (speed, attack, release) = switch (widget.motion) {
      AudioMotionPreset.ambient => (0.45, 0.13, 0.52),
      AudioMotionPreset.voice => (0.78, 0.07, 0.18),
      AudioMotionPreset.music => (1.0, 0.045, 0.25),
      AudioMotionPreset.energetic => (1.6, 0.025, 0.14),
    };
    final (level, phase) = _frame.value;
    final tau = widget.style == 'analogVu' ? 0.12 : (_target > level ? attack : release);
    final next = level + (_target - level) * (1 - math.exp(-dt / tau));
    if (next < 0.001 && _target == 0) {
      _ticker.stop();
      _frame.value = (0.0, phase);
      return;
    }
    _frame.value = (next, phase + dt * speed * next);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _ScenePainter(widget.style, widget.colors, widget.lightSurface, _frame),
      child: const SizedBox.expand(),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.style, this.colors, this.light, this.frame)
      : super(repaint: frame);

  final String style;
  final List<Color> colors;
  final bool light;
  final ValueNotifier<(double, double)> frame;

  @override
  bool shouldRepaint(_ScenePainter old) => old.style != style ||
      old.light != light || old.colors != colors || old.frame != frame;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final (energy, phase) = frame.value;
    final first = Color.lerp(colors.first, light ? Colors.black : Colors.white,
        light ? .34 : .24)!;
    final last = Color.lerp(colors.last, const Color(0xFF7663FF), .45)!;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height / 2);
    final unit = style == 'analogVu'
        ? math.min(size.width / 328, size.height / 196)
        : size.shortestSide / 328;
    canvas.scale(unit);
    switch (style) {
      case 'infinityTunnel':
        _tunnel(canvas, first, last, energy, phase);
        break;
      case 'analogVu':
        _meter(canvas, first, energy);
        break;
      case 'galaxy':
        _galaxy(canvas, first, last, energy, phase);
        break;
      case 'fluidMotion':
        _fluid(canvas, first, last, energy, phase);
        break;
    }
    canvas.restore();
  }

  void _tunnel(Canvas c, Color a, Color b, double e, double t) {
    final pen = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < 19; i++) {
      final depth = (i + (t * 3.6) % 1) / 19;
      final radius = 9 + 143 * depth * depth;
      final alpha = math.sin(depth * math.pi);
      pen
        ..color = Color.lerp(a, b, depth)!.withValues(alpha: alpha * (.64 + .36 * e))
        ..strokeWidth = .7 + depth * (1.9 + 2 * e);
      c.save();
      c.translate(18 * (1 - depth) * math.sin(t), 12 * (1 - depth) * math.cos(t));
      c.rotate(t * .26 + depth * (1.55 + e));
      c.drawRRect(RRect.fromRectAndRadius(
        Rect.fromCircle(center: Offset.zero, radius: radius),
        Radius.circular(radius * .49),
      ), pen);
      c.restore();
    }
  }

  void _galaxy(Canvas c, Color a, Color b, double e, double t) {
    final pen = Paint();
    c.rotate(-.42);
    // Fixed positions eliminate random flicker. Arm rotation and radial
    // expansion stop as soon as the input decays to silence.
    for (var i = 0; i < 360; i++) {
      final r = (i + 1) / 360;
      final scatter = ((i * 137) % 89) / 89 - .5;
      final theta = r * 5.5 + math.pi * (i % 2) + t * .36 + scatter * 1.1;
      final distance = (7 + r * 129 + scatter * 17) * (1 + e * .11);
      final pos = Offset(math.cos(theta) * distance,
          math.sin(theta) * distance * .60 + ((i * 19) % 23 - 11) * r);
      final brightness = .28 + .7 * ((i * 37) % 61) / 61;
      pen.color = Color.lerp(a, b, r)!.withValues(alpha: brightness);
      c.drawCircle(pos, (.45 + brightness * 1.2) * (1 + .45 * e), pen);
    }
    pen.shader = ui.Gradient.radial(Offset.zero, 39 + e * 18,
        [light ? a : Colors.white, a.withValues(alpha: .65), a.withValues(alpha: 0)],
        [0, .23, 1]);
    c.drawCircle(Offset.zero, 58, pen);
  }

  void _fluid(Canvas c, Color a, Color b, double e, double t) {
    final pen = Paint();
    for (var layer = 0; layer < 6; layer++) {
      final path = Path();
      final k = layer / 5;
      final tilt = t * .67 + k * 2.1;
      final axis = Offset.fromDirection(tilt, 125);
      pen.shader = ui.Gradient.linear(-axis, axis, [
        Color.lerp(a, b, k)!.withValues(alpha: .74),
        Color.lerp(b, a, k)!.withValues(alpha: .23),
      ]);
      for (var i = 0; i < 96; i++) {
        final theta = i * math.pi / 48;
        final ripple = math.sin(theta * 3 + tilt * 2) * .16 +
            math.cos(theta * 2 - t - k * 4) * .12;
        final radius = (99 - k * 57 + e * 18) * (1 + ripple);
        final p = Offset.fromDirection(theta, radius);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      c.drawPath(path, pen);
    }
  }

  void _meter(Canvas c, Color accent, double e) {
    const ink = Color(0xFF27231F);
    const red = Color(0xFFB43B21);
    const pivot = Offset(0, 62);
    const face = Rect.fromLTWH(-153, -88, 306, 176);
    final chassis = RRect.fromRectAndRadius(face, const Radius.circular(18));
    final pen = Paint()..color = ink;
    c.drawRRect(chassis.inflate(3), pen);
    pen.shader = ui.Gradient.linear(face.topCenter, face.bottomCenter,
        [const Color(0xFFFFF4CD), Color.lerp(const Color(0xFFE4C48D), accent, .12)!]);
    c.drawRRect(chassis, pen);
    pen.shader = null;

    void label(String text, Offset center, double size, Color color) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: TextStyle(
          color: color, fontSize: size, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(c, center - Offset(painter.width / 2, painter.height / 2));
      painter.dispose();
    }

    double angle(double level) => -math.pi / 2 + (level - .5) * 1.98;
    Offset point(double level, double radius) =>
        pivot + Offset.fromDirection(angle(level), radius);

    for (var i = 0; i <= 42; i++) {
      final f = i / 42;
      final major = i % 6 == 0;
      final color = i >= 36 ? red : ink;
      pen..color = color..strokeWidth = major ? 2 : 1;
      c.drawLine(point(f, 112), point(f, major ? 100 : 106), pen);
      if (major) label('${i - 42}', point(f, 126), 11, color);
    }
    label('RMS  ·  dBFS', const Offset(0, 17), 12, ink);
    pen..color = red..strokeWidth = 2.5;
    c.drawLine(pivot, point(e, 111), pen);
    c.drawCircle(pivot, 10, pen..color = ink);
    c.drawCircle(pivot, 4, pen..color = const Color(0xFFC8AC77));
  }
}
