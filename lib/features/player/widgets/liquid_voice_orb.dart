import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:waveforms_audio/waveforms_audio.dart';

import 'particle_orb_visualizer.dart';

/// The beUI liquid Voice Orb shader, driven by the player's output only.
class LiquidVoiceOrb extends StatefulWidget {
  const LiquidVoiceOrb({
    super.key,
    required this.levels,
    required this.mode,
    required this.motionPreset,
    this.sourceKey,
    this.artwork,
  });

  final Stream<double> levels;
  final ParticleOrbMode mode;
  final AudioMotionPreset motionPreset;
  final Object? sourceKey;
  final ColorScheme? artwork;

  @override
  State<LiquidVoiceOrb> createState() => _LiquidVoiceOrbState();
}

class _LiquidVoiceOrbState extends State<LiquidVoiceOrb>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _program;
  late final Ticker _ticker = createTicker(_tick);
  final _signal = _OrbMaterial();
  StreamSubscription<double>? _pcm;
  ui.FragmentShader? _shader;
  Duration? _previous;
  double _target = 0;
  double _lastPcm = -1;
  bool _reduced = false;
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _watchPcm();
  }

  Future<void> _load() async {
    try {
      final program = await (_program ??=
          ui.FragmentProgram.fromAsset('assets/beatboss_voice_orb.frag'));
      if (mounted) setState(() => _shader = program.fragmentShader());
    } catch (_) {
      if (!mounted) return;
      unawaited(_pcm?.cancel());
      _pcm = null;
      setState(() => _unavailable = true);
    }
  }

  void _watchPcm() {
    unawaited(_pcm?.cancel());
    if (_unavailable) return;
    _pcm = widget.levels.listen((value) {
      if (widget.mode != ParticleOrbMode.playing || _reduced) return;
      if (!value.isFinite) return;
      _target = value.clamp(0.0, 1.0);
      _lastPcm = _signal.clock;
    }, onError: (Object error, StackTrace stack) {
      _target = 0;
      _lastPcm = -1;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _ticker.stop();
      _previous = null;
      _target = 0;
      _lastPcm = -1;
      _signal.activity = 0;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(LiquidVoiceOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.levels != widget.levels) _watchPcm();
    if (widget.mode != oldWidget.mode ||
        widget.sourceKey != oldWidget.sourceKey) {
      _target = 0;
      _lastPcm = -1;
    }
  }

  void _tick(Duration now) {
    final dt =
        ((now - (_previous ?? now)).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _previous = now;
    final active = widget.mode == ParticleOrbMode.playing &&
        _signal.clock - _lastPcm < 0.25;
    final (attack, release) = switch (widget.motionPreset) {
      AudioMotionPreset.voice => (0.07, 0.17),
      AudioMotionPreset.music => (0.045, 0.22),
      AudioMotionPreset.ambient => (0.15, 0.60),
      AudioMotionPreset.energetic => (0.025, 0.14),
    };
    _signal.step(dt, active ? _target : 0.0, attack, release);
  }

  @override
  void dispose() {
    _ticker.dispose();
    unawaited(_pcm?.cancel());
    _signal.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_unavailable) {
      return ParticleOrbVisualizer(
        levels: widget.levels,
        mode: widget.mode,
        colors: [
          if (widget.artwork case final cover?) ...[
            cover.primary,
            cover.secondary,
            cover.tertiary
          ],
        ],
        motionPreset: widget.motionPreset,
        sourceKey: widget.sourceKey,
      );
    }
    final shader = _shader;
    if (shader == null) return const SizedBox.expand();
    return Semantics(
      label: 'Liquid Voice Orb',
      image: true,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<_OrbPigments>(
          tween: _OrbPigmentTween(end: _pigmentsFromArtwork(widget.artwork)),
          duration:
              _reduced ? Duration.zero : const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          builder: (context, colors, child) => CustomPaint(
            painter: _LiquidPainter(
              shader,
              _signal,
              MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0),
              _reduced,
              colors,
            ),
            child: child,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _OrbMaterial extends ChangeNotifier {
  double clock = 0;
  double seconds = 0;
  double activity = 0;

  void step(double dt, double target, double attack, double release) {
    clock += dt;
    activity += (target - activity) *
        (1 - math.exp(-dt / (target > activity ? attack : release)));
    seconds += dt * (1 + activity * 0.6);
    notifyListeners();
  }
}

typedef _OrbPigments = ({Color base, Color light, Color dark});

const _originalPigments = (
  base: Color(0xFFE8754D),
  light: Color(0xFFFFE0AC),
  dark: Color(0xFF346B52),
);

class _OrbPigmentTween extends Tween<_OrbPigments> {
  _OrbPigmentTween({super.end});

  @override
  _OrbPigments lerp(double t) => (
        base: Color.lerp(begin!.base, end!.base, t)!,
        light: Color.lerp(begin!.light, end!.light, t)!,
        dark: Color.lerp(begin!.dark, end!.dark, t)!,
      );
}

_OrbPigments _pigmentsFromArtwork(ColorScheme? artwork) {
  if (artwork == null) return _originalPigments;
  final primary = HSLColor.fromColor(artwork.primary);
  final shadow = HSLColor.fromColor(artwork.secondaryContainer);
  final highlight = HSLColor.fromColor(artwork.tertiary);
  return (
    base: primary.withLightness(primary.lightness.clamp(0.43, 0.64)).toColor(),
    light: highlight
        .withLightness(highlight.lightness.clamp(0.75, 0.90))
        .toColor(),
    dark: shadow.withLightness(shadow.lightness.clamp(0.15, 0.30)).toColor(),
  );
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(
      this.shader, this.signal, this.pixelRatio, this.reduced, this.pigments)
      : super(repaint: signal);

  final ui.FragmentShader shader;
  final _OrbMaterial signal;
  final double pixelRatio;
  final bool reduced;
  final _paint = Paint();
  final _OrbPigments pigments;

  void _putPigment(int start, Color color) {
    shader.setFloat(start, color.r);
    shader.setFloat(start + 1, color.g);
    shader.setFloat(start + 2, color.b);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.88;
    if (side <= 0) return;
    final activity = reduced ? 0.0 : signal.activity;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 - activity * 2);
    canvas.scale(1 + activity * 0.04, 1 - activity * 0.018);
    canvas.translate(-side / 2, -side / 2);
    shader.setFloat(0, side * pixelRatio);
    shader.setFloat(1, side * pixelRatio);
    shader.setFloat(2, pixelRatio);
    shader.setFloat(3, reduced ? 0 : signal.seconds);
    shader.setFloat(4, activity);
    _putPigment(5, pigments.base);
    _putPigment(8, pigments.light);
    _putPigment(11, pigments.dark);
    canvas.drawRect(Offset.zero & Size.square(side), _paint..shader = shader);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiquidPainter oldDelegate) =>
      oldDelegate.shader != shader ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.reduced != reduced ||
      oldDelegate.pigments != pigments;
}
