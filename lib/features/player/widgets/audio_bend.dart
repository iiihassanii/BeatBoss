import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/services/mpv_kit_bridge.dart' show PcmFrame;
import 'particle_orb_visualizer.dart';

/// Bounded envelope with fast attack, slower release, and a beat accent.
/// No microphone, synthetic beat, or changes to playback.
class AudioBendEnvelope {
  double level = 0;
  double _baseline = 0;

  double step(double input, double dt) {
    final sample = input.isFinite ? input.clamp(0.0, 1.0) : 0.0;
    final onset = ((sample - _baseline) * 2.8).clamp(0.0, 1.0);
    _baseline += (sample - _baseline) * (1 - math.exp(-dt / 0.38));
    final next = (sample * 0.56 + onset * 0.64).clamp(0.0, 1.0);
    level +=
        (next - level) * (1 - math.exp(-dt / (next > level ? 0.044 : 0.20)));
    if (level < 0.004) level = 0;
    return level;
  }
}

class AudioBendDriver extends StatefulWidget {
  const AudioBendDriver(
      {super.key,
      required this.source,
      required this.active,
      required this.sourceKey,
      required this.builder});

  final Stream<PcmFrame> source;
  final bool active;
  final Object? sourceKey;
  final Widget Function(BuildContext, ValueListenable<double>) builder;

  @override
  State<AudioBendDriver> createState() => _AudioBendDriverState();
}

class _AudioBendDriverState extends State<AudioBendDriver>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  final _signal = ValueNotifier(0.0);
  AudioBendEnvelope _envelope = AudioBendEnvelope();
  StreamSubscription<PcmFrame>? _subscription;
  Duration? _last;
  Duration? _lastAudio;
  double _latest = 0;
  bool _visible = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(AudioBendDriver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source != oldWidget.source ||
        widget.sourceKey != oldWidget.sourceKey) {
      _stop();
    }
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    if (!_visible || !_foreground || !widget.active) {
      _stop();
      return;
    }
    _subscription ??= widget.source.listen((frame) {
      if (frame.sampleRate < 8000) return;
      _latest = particleOrbLevel(frame.samples, frame.channels);
      _lastAudio = _last ?? Duration.zero;
    }, onError: (Object error, StackTrace stack) => _lastAudio = null);
    if (!_ticker.isActive) _ticker.start();
  }

  void _stop() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _ticker.stop();
    _last = _lastAudio = null;
    _envelope = AudioBendEnvelope();
    if (_signal.value != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _last == null) _signal.value = 0;
      });
    }
  }

  void _tick(Duration now) {
    final dt = ((now - (_last ?? now)).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    final lastAudio = _lastAudio;
    final fresh = lastAudio != null &&
        now - lastAudio < const Duration(milliseconds: 250);
    _signal.value = _envelope.step(fresh ? _latest : 0, dt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    _ticker.dispose();
    _signal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _signal);
}

class AudioBendSurface extends StatelessWidget {
  const AudioBendSurface(
      {super.key, required this.signal, required this.child, this.orb = false});
  final ValueListenable<double>? signal;
  final Widget child;
  final bool orb;

  @override
  Widget build(BuildContext context) {
    final signal = this.signal;
    if (signal == null) return child;
    return ClipRect(
      child: ValueListenableBuilder<double>(
        valueListenable: signal,
        child: child,
        builder: (context, energy, child) {
          if (energy == 0) return child!;
          final radians = energy * (orb ? 0.24 : 0.31);
          final scaleX = 1 + energy * (orb ? 0.21 : 0.61);
          final scaleY = 1 + energy * (orb ? -0.19 : 0.39);
          final matrix = Matrix4.identity()
            ..setEntry(0, 0, math.cos(radians) * scaleX)
            ..setEntry(1, 0, math.sin(radians) * scaleX)
            ..setEntry(0, 1, -math.sin(radians) * scaleY + energy * 0.28)
            ..setEntry(1, 1, math.cos(radians) * scaleY);
          return Transform(
              transform: matrix,
              alignment: Alignment.center,
              transformHitTests: false,
              child: child);
        },
      ),
    );
  }
}
