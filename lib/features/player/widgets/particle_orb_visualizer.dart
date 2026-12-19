import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:waveforms_audio/waveforms_audio.dart';

enum ParticleOrbMode { idle, playing, buffering }

/// RMS across channels, using the trailing PCM window. Opposite stereo phases
/// must not cancel each other. The player supplies post-DSP output, not mic input.
double particleOrbLevel(List<double> samples, int channels) {
  if (channels < 1) return 0;
  final frames = samples.length ~/ channels;
  final start = math.max(0, frames - 1536) * channels;
  final end = frames * channels;
  var energy = 0.0;
  var count = 0;
  for (var i = start; i < end; i++) {
    final value = samples[i];
    if (!value.isFinite) continue;
    final clipped = value.clamp(-1.0, 1.0);
    energy += clipped * clipped;
    count++;
  }
  if (count == 0) return 0;
  final rms = math.sqrt(energy / count);
  if (rms < 0.005) return 0;
  // A log-scale display gives soft recordings room to move without clipping
  // the animation on typical mastered music.
  return ((20 * math.log(rms) / math.ln10 + 42) / 42).clamp(0.0, 1.0);
}

/// A breathing sphere inspired by the supplied VoiceOrb canvas reference.
/// Silence decays to rest; synthetic loudness is never generated.
class ParticleOrbVisualizer extends StatefulWidget {
  const ParticleOrbVisualizer({
    super.key,
    required this.levels,
    required this.mode,
    required this.colors,
    required this.motionPreset,
    this.sourceKey,
  });

  final Stream<double> levels;
  final ParticleOrbMode mode;
  final List<Color> colors;
  final AudioMotionPreset motionPreset;
  final Object? sourceKey;

  @override
  State<ParticleOrbVisualizer> createState() => _ParticleOrbVisualizerState();
}

class _ParticleOrbVisualizerState extends State<ParticleOrbVisualizer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _scene = _OrbScene();
  StreamSubscription<double>? _levels;
  Duration? _lastTick;
  double _lastPcm = -1;
  double _target = 0;
  Offset? _pointer;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _ticker.stop();
      _lastTick = null;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(ParticleOrbVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.levels, widget.levels)) _listen();
    if (oldWidget.mode != widget.mode ||
        oldWidget.sourceKey != widget.sourceKey) {
      _target = 0;
      _lastPcm = -1;
    }
  }

  void _listen() {
    unawaited(_levels?.cancel());
    _levels = widget.levels.listen((level) {
      if (widget.mode != ParticleOrbMode.playing || !level.isFinite) return;
      _target = level.clamp(0.0, 1.0);
      _lastPcm = _scene.seconds;
    }, onError: (Object error, StackTrace stack) {
      _target = 0;
      _lastPcm = -1;
    });
  }

  void _tick(Duration elapsed) {
    final previous = _lastTick ?? elapsed;
    _lastTick = elapsed;
    // Don't jump or spin after the route was offstage or the app was paused.
    final dt = ((elapsed - previous).inMicroseconds / 1e6).clamp(0.0, 0.064);
    final active = widget.mode == ParticleOrbMode.playing &&
        _scene.seconds - _lastPcm <= 0.25;
    final goal = active ? _target : 0.0;
    final (attack, release) = switch (widget.motionPreset) {
      AudioMotionPreset.voice => (0.07, 0.18),
      AudioMotionPreset.music => (0.045, 0.23),
      AudioMotionPreset.ambient => (0.15, 0.65),
      AudioMotionPreset.energetic => (0.025, 0.13),
    };
    _scene.step(
      dt: dt,
      goal: goal,
      attack: attack,
      release: release,
      buffering: widget.mode == ParticleOrbMode.buffering,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    unawaited(_levels?.cancel());
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.colors.isEmpty ? scheme.primary : widget.colors.first;
    final secondary =
        widget.colors.length < 2 ? scheme.secondary : widget.colors[1];
    return Semantics(
      label: switch (widget.mode) {
        ParticleOrbMode.idle => 'Particle Orb, resting',
        ParticleOrbMode.playing => 'Particle Orb, playing',
        ParticleOrbMode.buffering => 'Particle Orb, buffering',
      },
      image: true,
      child: MouseRegion(
        onHover: (e) => _pointer = e.localPosition,
        onExit: (_) => _pointer = null,
        child: Listener(
          onPointerDown: (e) => _pointer = e.localPosition,
          onPointerMove: (e) => _pointer = e.localPosition,
          onPointerUp: (_) => _pointer = null,
          onPointerCancel: (_) => _pointer = null,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ParticleOrbPainter(
                scene: _scene,
                accent: accent,
                secondary: secondary,
                reduced: _reduced,
                buffering: widget.mode == ParticleOrbMode.buffering,
                pointer: () => _pointer,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbScene extends ChangeNotifier {
  double seconds = 0;
  double rotation = 0;
  double level = 0;
  double ring = 0;

  void step({
    required double dt,
    required double goal,
    required double attack,
    required double release,
    required bool buffering,
  }) {
    seconds += dt;
    final envelope = goal > level ? attack : release;
    level += (goal - level) * (1 - math.exp(-dt / envelope));
    ring += ((buffering ? 1.0 : 0.0) - ring) * (1 - math.exp(-dt / 0.18));
    rotation += (0.27 + level * 0.24 + ring * 1.35) * dt;
    notifyListeners();
  }
}

class _OrbDot {
  _OrbDot(this.x, this.y, this.z, this.angle);

  final double x, y, z, angle;
  double px = 0, py = 0, depth = 0, glow = 0;
}

class _ParticleOrbPainter extends CustomPainter {
  _ParticleOrbPainter({
    required this.scene,
    required this.accent,
    required this.secondary,
    required this.reduced,
    required this.buffering,
    required this.pointer,
  }) : super(repaint: scene);

  static const _count = 480;
  final _dots = List.generate(_count, (i) {
    final y = 1 - 2 * (i + 0.5) / _count;
    final r = math.sqrt(1 - y * y);
    final theta = i * math.pi * (3 - math.sqrt(5));
    return _OrbDot(r * math.cos(theta), y, r * math.sin(theta), theta);
  });
  final _paint = Paint();
  final _OrbScene scene;
  final Color accent;
  final Color secondary;
  final bool reduced;
  final bool buffering;
  final Offset? Function() pointer;

  @override
  void paint(Canvas canvas, Size size) {
    final span = math.min(size.shortestSide, 740.0);
    if (span < 1) return;
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final t = reduced ? 0.0 : scene.seconds;
    final level = reduced ? 0.0 : scene.level;
    final ring = reduced ? (buffering ? 1.0 : 0.0) : scene.ring;
    final touch = reduced ? null : pointer();
    final rotY = reduced ? 0.5 : scene.rotation;
    final rotX = 0.36 + math.sin(t * 0.52) * 0.07;
    final cosY = math.cos(rotY), sinY = math.sin(rotY);
    final cosX = math.cos(rotX), sinX = math.sin(rotX);
    final breathe = 1 + math.sin(t * 1.6) * 0.032;

    for (final dot in _dots) {
      final wave = math.sin(dot.y * 8 - t * 8 + dot.z * 2.4);
      final scale = breathe + level * (0.12 + 0.12 * wave);
      final x = dot.x * scale * (1 - ring) + math.cos(dot.angle) * ring;
      final y = dot.y * scale * (1 - ring) +
          math.sin(dot.angle * 3 + t * 2) * 0.06 * ring;
      final z = dot.z * scale * (1 - ring) + math.sin(dot.angle) * ring;
      final x1 = x * cosY + z * sinY;
      final z1 = -x * sinY + z * cosY;
      final y2 = y * cosX - z1 * sinX;
      final z2 = y * sinX + z1 * cosX;
      final perspective = 2.7 / (2.7 - z2);
      var px = cx + x1 * span * 0.33 * perspective;
      var py = cy + y2 * span * 0.33 * perspective;
      if (touch != null) {
        final dx = px - touch.dx;
        final dy = py - touch.dy;
        final dist = math.sqrt(dx * dx + dy * dy);
        final reach = span * 0.22;
        if (dist > 0.01 && dist < reach) {
          final push = (1 - dist / reach) * span * 0.064;
          px += dx / dist * push;
          py += dy / dist * push;
        }
      }
      dot.px = px;
      dot.py = py;
      dot.depth = z2;
      dot.glow = (level * (0.52 + 0.48 * wave) + ring * 0.55).clamp(0.0, 1.0);
    }

    _dots.sort((a, b) => a.depth.compareTo(b.depth));
    final resting = Color.lerp(accent, Colors.white, 0.67)!;
    final front = Color.lerp(secondary, Colors.white, 0.22)!;
    for (final dot in _dots) {
      final depth = ((dot.depth + 1.28) / 2.56).clamp(0.0, 1.0);
      final color =
          Color.lerp(resting, Color.lerp(accent, front, depth), dot.glow)!;
      _paint.color = color.withValues(alpha: 0.16 + 0.84 * depth);
      canvas.drawCircle(
        Offset(dot.px, dot.py),
        (span / 270).clamp(0.42, 3.2) * (0.65 + depth * 1.48 + dot.glow * 0.25),
        _paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticleOrbPainter old) =>
      old.accent != accent ||
      old.secondary != secondary ||
      old.reduced != reduced ||
      old.buffering != buffering;
}

/// Slow gradients behind the full-screen canvas, independent of picker style.
/// Uses the player's existing artwork palette, smoothly blending track changes.
class VisualizerArtworkBackdrop extends StatefulWidget {
  const VisualizerArtworkBackdrop({
    super.key,
    required this.scheme,
    this.strength = 0.85,
  });

  final ColorScheme scheme;
  final double strength;

  @override
  State<VisualizerArtworkBackdrop> createState() => _BackdropState();
}

class _BackdropState extends State<VisualizerArtworkBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 21),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<ColorScheme>(
        tween: _PaletteTween(end: widget.scheme),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
        builder: (context, scheme, child) => CustomPaint(
          painter: _ArtworkBackdropPainter(scheme, _motion, widget.strength),
          child: child,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PaletteTween extends Tween<ColorScheme> {
  _PaletteTween({super.end});

  @override
  ColorScheme lerp(double t) => ColorScheme.lerp(begin!, end!, t);
}

class _ArtworkBackdropPainter extends CustomPainter {
  _ArtworkBackdropPainter(this.scheme, this.motion, double strength)
      : strength = strength.clamp(0.0, 1.0),
        super(repaint: motion);

  final ColorScheme scheme;
  final Animation<double> motion;
  final double strength;
  final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    final t = motion.value * 2 * math.pi;
    const dark = Color(0xFF090A0F);
    _paint.shader = null;
    _paint.color = Color.lerp(dark, _vivid(scheme.primary), 0.26 * strength)!;
    canvas.drawRect(area, _paint);
    _glow(
      canvas,
      area,
      _vivid(scheme.primary),
      Alignment(-0.40 + 0.40 * math.sin(t), -0.48 + 0.32 * math.cos(t)),
      1.15,
      0.50 + 0.44 * strength,
    );
    _glow(
      canvas,
      area,
      _vivid(scheme.secondary),
      Alignment(0.63 + 0.36 * math.cos(t), 0.57 + 0.43 * math.sin(t)),
      1.07,
      0.44 + 0.32 * strength,
    );
    _glow(
      canvas,
      area,
      _vivid(scheme.tertiary),
      Alignment(0.57 * math.cos(t + 2), 0.49 * math.sin(t + 2)),
      0.82,
      0.38 + 0.28 * strength,
    );
    // Preserve contrast at the top and bottom player controls.
    _paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        dark.withValues(alpha: 0.42),
        Colors.transparent,
        Colors.transparent,
        dark.withValues(alpha: 0.53)
      ],
      stops: const [0, 0.18, 0.73, 1],
    ).createShader(area);
    canvas.drawRect(area, _paint);
  }

  Color _vivid(Color color) {
    final hsl = HSLColor.fromColor(color);
    // Keep the cover's hue. A nearly grey cover should stay nearly grey;
    // don't invent a dominant color when there isn't one.
    final saturation = hsl.saturation < 0.08
        ? hsl.saturation
        : hsl.saturation + (1.0 - hsl.saturation) * strength * 0.86;
    final lightness = hsl.lightness + (0.43 - hsl.lightness) * strength;
    return hsl.withSaturation(saturation).withLightness(lightness).toColor();
  }

  void _glow(Canvas canvas, Rect area, Color color, Alignment center,
      double radius, double alpha) {
    _paint.shader = RadialGradient(
      center: center,
      radius: radius,
      colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
      stops: const [0, 1],
    ).createShader(area);
    canvas.drawRect(area, _paint);
  }

  @override
  bool shouldRepaint(_ArtworkBackdropPainter old) =>
      old.scheme != scheme || old.strength != strength;
}
