import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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
    this.lightSurface = false,
  });

  final Stream<double> levels;
  final ParticleOrbMode mode;
  final List<Color> colors;
  final AudioMotionPreset motionPreset;
  final Object? sourceKey;
  final bool lightSurface;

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
                lightSurface: widget.lightSurface,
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
    required this.lightSurface,
    required this.accent,
    required this.secondary,
    required this.reduced,
    required this.buffering,
    required this.pointer,
  }) : super(repaint: scene);

  final bool lightSurface;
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
    final ink = lightSurface ? const Color(0xff041720) : Colors.white;
    final resting = Color.lerp(accent, ink, 0.67)!;
    final front = Color.lerp(secondary, ink, 0.22)!;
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
      old.lightSurface != lightSurface ||
      old.accent != accent ||
      old.secondary != secondary ||
      old.reduced != reduced ||
      old.buffering != buffering;
}

enum VisualizerBackdropStyle {
  cover('Cover Gradient'),
  mesh('Mesh', 0xFF6151E8, 0xFFF06FA9, 0xFFAB66DD),
  grain('Grain', 0xFF6817F0, 0xFF07BDEE, 0xFFEBA9FF),
  grainSunset('Grain: Sunset', 0xFFF78629, 0xFFFFCD58, 0xFFE23A87),
  grainPastel('Grain: Pastel', 0xFFFFCADF, 0xFFFFF0C1, 0xFFC5D8FF),
  meshAurora('Mesh: Aurora', 0xFF00EBAB, 0xFF206CF2, 0xFFA82BE9),
  meshCitrus('Mesh: Citrus', 0xFFE9EA20, 0xFFFC9718, 0xFFFF542A),
  warp('Warp', 0xFF9A77FF, 0xFF6737E5, 0xFF221538),
  waves('Waves', 0xFFFFBA17, 0xFFD7830A, 0xFFF6C241),
  voronoi('Voronoi', 0xFFFF8048, 0xFFFFE145, 0xFFBA4224),
  swirl('Swirl', 0xFFFDC8C9, 0xFFE56B7B, 0xFF721D45),
  orbit('Orbit', 0xFFFFCC69, 0xFFFF7924, 0xFFE84228),
  grid('Grid', 0xFFF9FAFF, 0xFFFFAA29, 0xFF776042),
  smoke('Smoke', 0xFFF7F7FA, 0xFFB7BDD3, 0xFF6E7080),
  radial('Radial', 0xFF14BBFF, 0xFF10FFE0, 0xFFF4FCFF),
  neuro('Neuro', 0xFFF6FCFF, 0xFF3C90FF, 0xFF0B3E9A),
  water('Water', 0xFFD3E0E9, 0xFF798998, 0xFFF3FCFF),
  metaballs('Metaballs', 0xFFE94FE6, 0xFF4C99FA, 0xFF6D2ECD),
  rays('Rays', 0xFFFFC968, 0xFFFC791C, 0xFF942518),
  spiral('Spiral', 0xFF785CFF, 0xFFF454A5, 0xFF47258D),
  dither('Dither', 0xFF00EDA2, 0xFF08A978, 0xFF0B443C),
  pulse('Pulse', 0xFF00D9F2, 0xFF7028EF, 0xFFF01DC6),
  panels('Panels', 0xFFF5396B, 0xFFFFBA18, 0xFF387CF9, 0xFF00ECA8),
  staticMesh('Static Mesh', 0xFFF78942, 0xFFEC478D, 0xFF405CEF),
  staticMeshDusk('Static Mesh: Dusk', 0xFF4A2D79, 0xFF7696DA, 0xFFF2A7C6),
  radialEmber('Radial: Ember', 0xFFFC591B, 0xFFFFC91F, 0xFF7E1B0B),
  simplex('Simplex', 0xFFF470C6, 0xFF69C7FC, 0xFF331766),
  perlin('Perlin', 0xFF03F0CF, 0xFF0B9E9B, 0xFF063841);

  const VisualizerBackdropStyle(this.label,
      [this.first, this.second, this.third, this.fourth]);
  final String label;
  final int? first, second, third, fourth;

  static const preferred = [
    cover,
    mesh,
    grain,
    grainSunset,
    grainPastel,
    meshAurora,
    meshCitrus,
    warp,
    voronoi,
    swirl,
    radial,
    neuro,
  ];

  static final menuOrder = List<VisualizerBackdropStyle>.unmodifiable([
    ...preferred,
    ...values.where((style) => !preferred.contains(style)),
  ]);

  bool get textured =>
      this == grain || this == grainSunset || this == grainPastel;
  bool get stationary =>
      this == staticMesh ||
      this == staticMeshDusk ||
      this == radial ||
      this == radialEmber ||
      this == grid;

  static VisualizerBackdropStyle fromId(String id) => menuOrder.firstWhere(
        (style) => style.name == id,
        orElse: () => cover,
      );
}

/// Slow gradients behind the full-screen canvas, independent of picker style.
/// Uses the player's existing artwork palette, smoothly blending track changes.
class VisualizerArtworkBackdrop extends StatefulWidget {
  const VisualizerArtworkBackdrop({
    super.key,
    required this.scheme,
    this.strength = 0.85,
    this.style = VisualizerBackdropStyle.cover,
    this.coverColors = true,
    this.faithfulCover = false,
  });

  final ColorScheme scheme;
  final double strength;
  final VisualizerBackdropStyle style;
  final bool coverColors;
  final bool faithfulCover;

  @override
  State<VisualizerArtworkBackdrop> createState() => _BackdropState();
}

class _BackdropState extends State<VisualizerArtworkBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 21),
  );

  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didUpdateWidget(VisualizerArtworkBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) _syncMotion();
  }

  void _syncMotion() {
    if (_reduced || widget.style.stationary) {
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
    final style = widget.style;
    final palette = _backdropPalette(widget.scheme, style, widget.coverColors);
    return RepaintBoundary(
      child: TweenAnimationBuilder<ColorScheme>(
        tween: _PaletteTween(end: palette),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
        builder: (context, scheme, child) => CustomPaint(
          painter: _ArtworkBackdropPainter(scheme, _motion, widget.strength,
              widget.style, widget.coverColors,
              faithfulCover: widget.faithfulCover),
          child: child,
        ),
        child: widget.style.textured
            ? const RepaintBoundary(
                child: CustomPaint(
                painter: _GrainDustPainter(),
                child: SizedBox.expand(),
              ))
            : const SizedBox.expand(),
      ),
    );
  }
}

ColorScheme _backdropPalette(
        ColorScheme scheme, VisualizerBackdropStyle style, bool coverColors) =>
    coverColors || style.first == null
        ? scheme
        : scheme.copyWith(
            primary: Color(style.first!),
            secondary: Color(style.second!),
            tertiary: Color(style.third!),
            surfaceTint: Color(style.fourth ?? style.first!));

/// Draws a deterministic frame of a preset for previews and video encoding.
void paintStaticVisualizerBackdrop(
  Canvas canvas,
  Size size, {
  required ColorScheme scheme,
  required VisualizerBackdropStyle style,
  required double strength,
  required bool coverColors,
  double phase = 0,
}) {
  _ArtworkBackdropPainter(
          _backdropPalette(scheme, style, coverColors),
          AlwaysStoppedAnimation(style.stationary ? 0.0 : phase),
          strength,
          style,
          coverColors)
      .paint(canvas, size);
  if (style.textured) const _GrainDustPainter().paint(canvas, size);
}

class _PaletteTween extends Tween<ColorScheme> {
  _PaletteTween({super.end});

  @override
  ColorScheme lerp(double t) => ColorScheme.lerp(begin!, end!, t);
}

class _ArtworkBackdropPainter extends CustomPainter {
  _ArtworkBackdropPainter(
      this.scheme, this.motion, double strength, this.style, this.coverColors,
      {this.faithfulCover = false})
      : strength = strength.clamp(0.0, 1.0),
        super(repaint: motion);

  final ColorScheme scheme;
  final Animation<double> motion;
  final double strength;
  final VisualizerBackdropStyle style;
  final bool coverColors;
  final bool faithfulCover;
  final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
    final t = motion.value * 2 * math.pi;
    const dark = Color(0xFF090A0F);
    _paint.shader = null;
    _paint.color = Color.lerp(dark, _vivid(scheme.primary), 0.26 * strength)!;
    canvas.drawRect(area, _paint);
    switch (style) {
      case VisualizerBackdropStyle.cover:
        _cover(canvas, area, t);
      case VisualizerBackdropStyle.mesh:
      case VisualizerBackdropStyle.meshAurora:
      case VisualizerBackdropStyle.meshCitrus:
        _mesh(canvas, area, t + (style.index - 1) * 0.68);
      case VisualizerBackdropStyle.staticMesh:
      case VisualizerBackdropStyle.staticMeshDusk:
        _mesh(canvas, area,
            style == VisualizerBackdropStyle.staticMesh ? 0.9 : 2.8);
      case VisualizerBackdropStyle.grain:
      case VisualizerBackdropStyle.grainSunset:
      case VisualizerBackdropStyle.grainPastel:
        _grain(canvas, area, t + (style.index - 2) * 0.71);
      case VisualizerBackdropStyle.warp:
        _warp(canvas, area, t);
      case VisualizerBackdropStyle.waves:
        _waves(canvas, area, t);
      case VisualizerBackdropStyle.voronoi:
        _voronoi(canvas, area, t);
      case VisualizerBackdropStyle.swirl:
        _spirals(canvas, area, t, broad: true);
      case VisualizerBackdropStyle.orbit:
        _dotsField(canvas, area, t, orbit: true);
      case VisualizerBackdropStyle.grid:
        _dotsField(canvas, area, t, orbit: false);
      case VisualizerBackdropStyle.smoke:
        _rings(canvas, area, t);
      case VisualizerBackdropStyle.radial:
      case VisualizerBackdropStyle.radialEmber:
        _radial(canvas, area,
            ember: style == VisualizerBackdropStyle.radialEmber);
      case VisualizerBackdropStyle.neuro:
        _shimmer(canvas, area, t, water: false);
      case VisualizerBackdropStyle.water:
        _shimmer(canvas, area, t, water: true);
      case VisualizerBackdropStyle.metaballs:
        _noiseField(canvas, area, t, mode: 0);
      case VisualizerBackdropStyle.rays:
        _rays(canvas, area, t);
      case VisualizerBackdropStyle.spiral:
        _spirals(canvas, area, t, broad: false);
      case VisualizerBackdropStyle.dither:
        _dither(canvas, area, t);
      case VisualizerBackdropStyle.pulse:
        _pulse(canvas, area, t);
      case VisualizerBackdropStyle.panels:
        _panels(canvas, area, t);
      case VisualizerBackdropStyle.simplex:
        _noiseField(canvas, area, t, mode: 1);
      case VisualizerBackdropStyle.perlin:
        _noiseField(canvas, area, t, mode: 2);
    }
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
    canvas.restore();
  }

  void _cover(Canvas canvas, Rect area, double t) {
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
  }

  void _mesh(Canvas canvas, Rect area, double t) {
    final colors = [
      _vivid(scheme.primary),
      _vivid(scheme.secondary),
      _vivid(scheme.tertiary),
      _vivid(scheme.primary)
    ];
    const placement = [
      Offset(-0.57, -0.42),
      Offset(0.50, 0.66),
      Offset(0.68, -0.54),
      Offset(-0.68, 0.61)
    ];
    for (var i = 0; i < colors.length; i++) {
      final p = placement[i];
      final phase = t + i * 1.43;
      _glow(
          canvas,
          area,
          colors[i],
          Alignment(
            p.dx + 0.36 * math.sin(phase),
            p.dy + 0.41 * math.cos(phase),
          ),
          i.isEven ? 0.93 : 0.72,
          0.48 + 0.44 * strength);
    }
    _glow(
        canvas,
        area,
        _vivid(scheme.tertiary),
        Alignment(0.27 * math.sin(t), 0.27 * math.cos(t)),
        0.47,
        0.33 + 0.23 * strength);
  }

  void _grain(Canvas canvas, Rect area, double t) {
    final sunset =
        faithfulCover && style == VisualizerBackdropStyle.grainSunset;
    final pastel =
        faithfulCover && style == VisualizerBackdropStyle.grainPastel;
    final one = _vivid(pastel ? scheme.tertiary : scheme.primary);
    final two = _vivid(pastel ? scheme.primary : scheme.tertiary);
    final edge = _vivid(pastel ? scheme.tertiary : scheme.secondary);
    final a = (pastel ? 0.39 : 0.53) + 0.45 * strength;
    for (final side in [-1.0, 1.0]) {
      final center = Alignment(
        (sunset ? side * 0.69 : side * 0.93) + 0.22 * math.sin(t + side),
        (sunset ? 0.47 + side * 0.31 : side * -0.79) +
            0.23 * math.cos(t + side),
      );
      _paint.shader = RadialGradient(
        center: center,
        radius: pastel
            ? 1.33
            : sunset
                ? 0.89
                : 1.02,
        colors: [
          one.withValues(alpha: a),
          one.withValues(alpha: a),
          edge.withValues(alpha: a),
          two.withValues(alpha: a * 0.72),
          two.withValues(alpha: 0)
        ],
        stops: pastel
            ? const [0, 0.12, 0.27, 0.49, 1]
            : const [0, 0.36, 0.47, 0.61, 1],
      ).createShader(area);
      canvas.drawRect(area, _paint);
    }
  }

  void _warp(Canvas canvas, Rect area, double t) {
    final colors = [
      _vivid(scheme.primary),
      _vivid(scheme.tertiary),
      _vivid(scheme.secondary)
    ];
    final w = area.width;
    final h = area.height;
    _glow(canvas, area, colors.first, const Alignment(-0.14, -0.30), 1.1, 0.52);
    for (var n = 0; n < 5; n++) {
      final phase = t + n * 1.18;
      final dx = w * (0.10 * math.sin(phase));
      final dy = h * (0.10 * math.cos(phase));
      final color = colors[n % colors.length];
      final x = w * (-0.54 + n * 0.28);
      final fold = Path()
        ..moveTo(x - w * 0.34, -h * 0.12)
        ..cubicTo(x + w * 1.16 + dx, h * 0.06, x - w * 0.79, h * 0.56,
            x + w * 0.53 + dx, h * 0.59 + dy)
        ..cubicTo(x + w * 1.17, h * 0.62, x - w * 0.42, h * 0.88, x + w * 0.64,
            h * 1.14)
        ..lineTo(x + w * 0.25, h * 1.14)
        ..cubicTo(x - w * 0.73, h * 0.90, x + w * 0.81, h * 0.70,
            x + w * 0.17 + dx, h * 0.66 + dy)
        ..cubicTo(x - w * 0.97, h * 0.58, x + w * 0.64 + dx, h * 0.05,
            x - w * 0.54, -h * 0.12)
        ..close();
      _paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xC20B0819),
          Color.lerp(color, Colors.white, 0.24)!
              .withValues(alpha: 0.70 + 0.20 * strength),
          color.withValues(alpha: 0.51),
          const Color(0xD0080716),
          color.withValues(alpha: 0.72),
        ],
        stops: const [0, 0.30, 0.54, 0.78, 1],
      ).createShader(area);
      canvas.drawPath(fold, _paint);
      _paint.shader = null;
      _paint.color = color.withValues(alpha: 0.27 + 0.23 * strength);
      _paint.style = PaintingStyle.stroke;
      _paint.strokeWidth = 1.1;
      canvas.drawPath(fold, _paint);
      _paint.style = PaintingStyle.fill;
    }
  }

  void _waves(Canvas canvas, Rect area, double t) {
    final colors = [
      _vivid(scheme.primary),
      _vivid(scheme.secondary),
      _vivid(scheme.tertiary)
    ];
    final w = area.width, h = area.height;
    _glow(
        canvas, area, colors.first, const Alignment(-0.20, -0.72), 1.17, 0.48);
    _glow(canvas, area, colors.last, const Alignment(0.58, 0.60), 1.12, 0.30);
    _paint.style = PaintingStyle.stroke;
    _paint.strokeJoin = StrokeJoin.round;
    _paint.strokeCap = StrokeCap.round;
    final count = (h / 27).round().clamp(9, 29);
    for (var row = -1; row <= count; row++) {
      final base = h * (row + 0.7) / count;
      final line = Path();
      for (var segment = -2; segment <= 40; segment++) {
        final x = w * (segment / 38 + 0.017 * math.sin(t + row * 0.12));
        final y = base +
            (segment.isEven ? -1 : 1) * h / (count * 2.9) +
            0.021 * h * math.sin(segment * 0.29 + t + row * 0.28);
        if (segment == -2) {
          line.moveTo(x, y);
        } else {
          line.lineTo(x, y);
        }
      }
      final color =
          Color.lerp(colors.first, colors.last, (row / count).clamp(0.0, 1.0))!;
      _paint.shader = null;
      _paint.strokeWidth = (w / 185).clamp(1.2, 3.5);
      _paint.color = color.withValues(alpha: 0.40 + 0.35 * strength);
      canvas.drawPath(line, _paint);
    }
    _paint.style = PaintingStyle.fill;
  }

  Color get _main => _vivid(scheme.primary);
  Color get _second => _vivid(scheme.secondary);
  Color get _third => _vivid(scheme.tertiary);

  void _solid(Canvas canvas, Path path, Color color, {double stroke = 0}) {
    _paint
      ..shader = null
      ..color = color
      ..style = stroke == 0 ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, _paint);
    _paint.style = PaintingStyle.fill;
  }

  void _voronoi(Canvas canvas, Rect area, double t) {
    final points = List.generate(
        12,
        (i) => Offset(
              area.width * ((i % 3 + 0.5) / 3 + 0.090 * math.sin(t + i * 2.3)),
              area.height *
                  ((i ~/ 3 + 0.5) / 4 + 0.065 * math.cos(t + i * 1.73)),
            ));
    final colors = [_main, _second, _third];
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      var poly = [
        area.topLeft,
        area.topRight,
        area.bottomRight,
        area.bottomLeft
      ];
      for (var j = 0; j < points.length && poly.isNotEmpty; j++) {
        if (j == i) continue;
        final mid = (point + points[j]) / 2;
        final direction = points[j] - point;
        double side(Offset p) =>
            (p.dx - mid.dx) * direction.dx + (p.dy - mid.dy) * direction.dy;
        final next = <Offset>[];
        for (var k = 0; k < poly.length; k++) {
          final a = poly[k], b = poly[(k + 1) % poly.length];
          final da = side(a), db = side(b);
          if (da <= 0) next.add(a);
          if ((da <= 0) != (db <= 0))
            next.add(Offset.lerp(a, b, da / (da - db))!);
        }
        poly = next;
      }
      if (poly.isEmpty) continue;
      final path = Path()..addPolygon(poly, true);
      _solid(canvas, path,
          colors[i % 3].withValues(alpha: 0.25 + 0.41 * strength));
      _solid(canvas, path, colors[(i + 1) % 3].withValues(alpha: 0.44),
          stroke: 1.5);
    }
  }

  void _spirals(Canvas canvas, Rect area, double t, {required bool broad}) {
    final c = Offset(area.width * 0.52, area.height * 0.46);
    final r = area.longestSide * 0.73;
    final colors = [_main, _second, _third];
    _glow(canvas, area, colors.last, const Alignment(0.1, -0.15), 1.02, 0.53);
    final arms = broad ? 3 : 6;
    for (var i = 0; i < arms; i++) {
      final path = Path();
      for (var j = 0; j <= 110; j++) {
        final p = j / 110;
        final angle = i * math.pi * 2 / arms +
            p * (broad ? 8.6 : 10.4) +
            0.30 * math.sin(t) +
            0.15 * math.sin(t + 12 * p);
        final distance = r * p;
        final x = c.dx + math.cos(angle) * distance;
        final y = c.dy + math.sin(angle) * distance * (broad ? 0.85 : 1.05);
        if (j == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final w = area.shortestSide * (broad ? 0.21 : 0.035);
      _solid(canvas, path, colors[i % 3].withValues(alpha: broad ? 0.46 : 0.27),
          stroke: w * 1.6);
      _solid(
          canvas, path, colors[i % 3].withValues(alpha: 0.47 + 0.33 * strength),
          stroke: w);
      _solid(canvas, path,
          Color.lerp(colors[i % 3], Colors.white, 0.3)!.withValues(alpha: 0.29),
          stroke: w * 0.18);
    }
  }

  void _dotsField(Canvas canvas, Rect area, double t, {required bool orbit}) {
    final colors = [_main, _second, _third];
    final size = area.shortestSide;
    _paint.shader = null;
    if (!orbit) {
      final step = (size / 15).clamp(14.0, 31.0);
      for (var y = step / 2; y < area.height; y += step) {
        for (var x = step / 2; x < area.width; x += step) {
          _paint.color = colors[1].withValues(alpha: 0.41 + 0.27 * strength);
          _paint.style = PaintingStyle.stroke;
          _paint.strokeWidth = 0.9;
          canvas.drawCircle(Offset(x, y), step * 0.16, _paint);
          _paint.style = PaintingStyle.fill;
          _paint.color = colors[0].withValues(alpha: 0.35 + 0.3 * strength);
          canvas.drawCircle(Offset(x, y), step * 0.078, _paint);
        }
      }
      return;
    }
    final center = Offset(area.width * 0.5, area.height * 0.48);
    _glow(canvas, area, colors.last, const Alignment(0, -0.04), 0.86, 0.48);
    _paint.shader = null;
    for (var ring = 0; ring < 8; ring++) {
      final radius = size * (0.10 + ring * 0.065);
      final count = 10 + 5 * ring;
      for (var j = 0; j < count; j++) {
        final a = j * 2 * math.pi / count + (ring.isEven ? t : -t) + ring * 0.7;
        final p = center +
            Offset(radius * math.cos(a),
                radius * (0.52 + ring * 0.08) * math.sin(a));
        final glow = 0.43 + 0.27 * math.sin(a + ring);
        _paint.color =
            colors[ring % 3].withValues(alpha: glow + 0.22 * strength);
        canvas.drawCircle(p, size * (0.012 - ring * 0.0008), _paint);
      }
    }
  }

  void _rings(Canvas canvas, Rect area, double t) {
    final center = Offset(area.width * 0.5, area.height * 0.44);
    final span = area.shortestSide;
    for (var ring = 0; ring < 26; ring++) {
      final path = Path();
      for (var j = 0; j <= 90; j++) {
        final a = math.pi * 2 * j / 90;
        final r = span *
            (0.22 +
                ring * 0.0035 +
                0.034 * math.sin(a * 4 + t + ring * 0.26) +
                0.021 * math.cos(a * 7 - t + ring * 0.39));
        final p = center +
            Offset(
                r * math.cos(a), r * (1.16 + 0.13 * math.sin(t)) * math.sin(a));
        if (j == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      final color = Color.lerp(_main, _third, ring / 26)!;
      _solid(canvas, path, color.withValues(alpha: 0.035 + 0.08 * strength),
          stroke: (span / 105).clamp(1.2, 6.0));
    }
  }

  void _radial(Canvas canvas, Rect area, {required bool ember}) {
    final gain = 0.39 + 0.58 * strength;
    _paint.shader = RadialGradient(
      center:
          ember ? const Alignment(0.16, 0.20) : const Alignment(-0.08, -0.16),
      radius: ember ? 0.77 : 0.91,
      colors: [
        _second.withValues(alpha: gain),
        _main.withValues(alpha: gain),
        _third.withValues(alpha: gain * 0.55),
        _third.withValues(alpha: 0)
      ],
      stops: const [0, 0.29, 0.66, 1],
    ).createShader(area);
    canvas.drawRect(area, _paint);
  }

  void _shimmer(Canvas canvas, Rect area, double t, {required bool water}) {
    final color = water ? _third : _second;
    final w = area.width, h = area.height;
    _glow(canvas, area, _main, const Alignment(-0.24, -0.45), 1.23,
        water ? 0.67 : 0.31);
    final count = water ? 24 : 47;
    for (var row = 0; row < count; row++) {
      final p = row / count;
      final base = h * (water ? p * p : p);
      final path = Path();
      for (var n = 0; n <= 55; n++) {
        final u = n / 55;
        final a = (u * (water ? 13.0 : 22.0) + p * 5.0 + t);
        final ripple = math.sin(a) * math.sin(10.0 * p + u * 5.0 - t);
        final interference = math.sin(a * 1.73 - 4 * p + t);
        final y = base + h * (0.034 * ripple + 0.010 * interference);
        if (n == 0) {
          path.moveTo(0, y);
        } else {
          path.lineTo(w * u, y);
        }
      }
      final alpha =
          0.09 + strength * (0.10 + 0.24 * (0.5 + 0.5 * math.sin(p * 33 + t)));
      _solid(canvas, path, color.withValues(alpha: alpha),
          stroke: water ? 1.75 : 1.2);
    }
  }

  void _noiseField(Canvas canvas, Rect area, double t, {required int mode}) {
    const n = 20;
    const m = 32;
    final c0 = const Color(0xFF080A12);
    final c1 = _main, c2 = _second, c3 = _third;
    final vertices = <Offset>[];
    final colors = <Color>[];
    final edges = <int>[];
    const xs = [0.24, 0.74, 0.56];
    const ys = [0.27, 0.64, 0.41];
    final balls = List.generate(
        3,
        (i) => Offset(xs[i] + 0.14 * math.cos(t + i * 2.35),
            ys[i] + 0.11 * math.sin(t + i * 2.1)));
    for (var y = 0; y <= m; y++) {
      for (var x = 0; x <= n; x++) {
        final u = x / n, v = y / m;
        vertices.add(Offset(u * area.width, v * area.height));
        double value;
        if (mode == 0) {
          var field = 0.0;
          for (final ball in balls) {
            final dx = u - ball.dx, dy = v - ball.dy;
            field += 0.0065 / (0.0014 + dx * dx + dy * dy * 1.1);
          }
          value = ((field - 0.16) * 4).clamp(0.0, 1.0);
        } else {
          final a = math.sin(13 * u + 4 * math.sin(v * 5.3 - t) + t);
          final b = math.cos(v * 10.8 + 2 * math.cos(u * 5.7 + t) - t * 0.7);
          final c = math.sin(16 * u + 22 * v + t);
          value = (0.48 + 0.24 * a + 0.19 * b + 0.09 * c).clamp(0.0, 1.0);
        }
        final color = switch (mode) {
          0 =>
            Color.lerp(c0, Color.lerp(c1, c2, (u * 0.75 + v * 0.25))!, value),
          1 => Color.lerp(c3, Color.lerp(c1, c2, value)!, 0.35 + 0.65 * value),
          _ => Color.lerp(c0, c1, (value * value - 0.10).clamp(0.0, 1.0)),
        }!;
        colors.add(Color.lerp(c0, color, 0.46 + 0.54 * strength)!);
        if (x < n && y < m) {
          final i = y * (n + 1) + x, below = i + n + 1;
          edges.addAll([i, i + 1, below, i + 1, below + 1, below]);
        }
      }
    }
    final mesh = ui.Vertices(ui.VertexMode.triangles, vertices,
        colors: colors, indices: edges);
    _paint.shader = null;
    _paint.color = Colors.white;
    canvas.drawVertices(mesh, BlendMode.srcOver, _paint);
    mesh.dispose();
  }

  void _rays(Canvas canvas, Rect area, double t) {
    final center =
        Offset(area.width * (0.40 + 0.40 * math.sin(t)), -area.height * 0.09);
    final c1 = _main, c2 = _second;
    _glow(canvas, area, c2, Alignment(center.dx / area.width * 2 - 1, -0.95),
        0.85, 0.60);
    for (var i = 0; i < 17; i++) {
      final shift = i / 16 + 0.08 * math.sin(t + i);
      final x = area.width * (-1.1 + 3.2 * shift);
      final w =
          area.width * (0.018 + 0.12 * (0.5 + 0.5 * math.sin(i * 2.1 + t)));
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(x - w, area.height)
        ..lineTo(x + w, area.height)
        ..close();
      _paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          c1.withValues(alpha: 0.26 + 0.35 * strength),
          c2.withValues(alpha: 0)
        ],
      ).createShader(area);
      canvas.drawPath(path, _paint);
    }
  }

  void _dither(Canvas canvas, Rect area, double t) {
    const pattern = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
    final stride = math
        .max(area.shortestSide / 61, area.longestSide / 112)
        .clamp(4.0, 18.0);
    final rows = (area.height / stride).ceil(),
        cols = (area.width / stride).ceil();
    final path = Path();
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final x = col / cols, y = row / rows;
        final signal = 0.40 +
            0.26 * math.sin(10 * x + 8 * y + t) +
            0.21 * math.cos(16 * y - 9 * x + t) +
            0.11 * math.sin(21 * x - t);
        if (signal * (0.69 + 0.31 * strength) >
            pattern[(row % 4) * 4 + col % 4] / 16) {
          path.addRect(Rect.fromLTWH(
              col * stride, row * stride, stride * 0.71, stride * 0.71));
        }
      }
    }
    _solid(canvas, path, _main.withValues(alpha: 0.36 + 0.40 * strength));
  }

  void _pulse(Canvas canvas, Rect area, double t) {
    final colors = [_main, _second, _third];
    for (var i = 0; i < 8; i++) {
      final q = 0.5 + 0.5 * math.sin(t + i * 0.26);
      final inset = area.shortestSide * (0.022 + 0.014 * i + 0.013 * q);
      final path = Path()
        ..addRRect(RRect.fromRectAndRadius(
            area.deflate(inset), Radius.circular(19 + 2.0 * i)));
      _solid(
          canvas,
          path,
          colors[i % 3]
              .withValues(alpha: (0.37 + 0.40 * strength) * (1 - i / 8)),
          stroke: 1.7 + 2.8 * q);
    }
  }

  void _panels(Canvas canvas, Rect area, double t) {
    final colors = [_main, _second, _third, _vivid(scheme.surfaceTint)];
    final w = area.width, h = area.height;
    for (var i = -1; i < 5; i++) {
      final x = w * (i * 0.32 - 0.11 + 0.095 * math.sin(t + i));
      final c = colors[(i + 4) % 4];
      final p = Path()
        ..moveTo(x + w * 0.24, -h * 0.1)
        ..lineTo(x + w * 0.52, -h * 0.1)
        ..lineTo(x + w * 0.25, h * 1.1)
        ..lineTo(x - w * 0.04, h * 1.1)
        ..close();
      _paint.shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          c.withValues(alpha: 0.90),
          c.withValues(alpha: 0.35 + 0.30 * strength)
        ],
      ).createShader(area);
      canvas.drawPath(p, _paint);
      _solid(canvas, p, c.withValues(alpha: 0.9), stroke: 1.0);
    }
  }

  Color _vivid(Color color) {
    final hsl = HSLColor.fromColor(color);
    if (faithfulCover) {
      return hsl
          .withLightness(hsl.lightness * (0.66 + 0.34 * strength))
          .toColor();
    }
    if (!coverColors && style == VisualizerBackdropStyle.grainPastel) {
      return hsl
          .withLightness((hsl.lightness * 0.89).clamp(0.0, 1.0))
          .toColor();
    }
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
      old.scheme != scheme ||
      old.strength != strength ||
      old.style != style ||
      old.coverColors != coverColors ||
      old.faithfulCover != faithfulCover;
}

/// Static grain rendered separately; the moving palette doesn't rebuild it.
class _GrainDustPainter extends CustomPainter {
  const _GrainDustPainter();

  static final _samples = _generate();

  static List<Offset> _generate() {
    final random = math.Random(7821);
    return List.generate(
        3200, (_) => Offset(random.nextDouble(), random.nextDouble()),
        growable: false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lighter = Paint()..color = const Color(0x24FFFFFF);
    final darker = Paint()..color = const Color(0x27090412);
    for (var i = 0; i < _samples.length; i++) {
      final p = _samples[i];
      canvas.drawCircle(Offset(p.dx * size.width, p.dy * size.height),
          i % 3 == 0 ? 0.69 : 0.43, i.isEven ? lighter : darker);
    }
  }

  @override
  bool shouldRepaint(_GrainDustPainter oldDelegate) => false;
}
