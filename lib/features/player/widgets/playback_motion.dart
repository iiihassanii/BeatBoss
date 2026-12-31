import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/beatboss_motion.dart';

/// Motion that belongs to playback rather than navigation.
///
/// Every surface that moves because audio is running goes through this file so
/// one rule holds for every theme:
///
///  * nothing turns, sweeps or breathes unless the player is actually producing
///    sound (a paused or buffering track holds a still frame),
///  * nothing moves at all when the OS or the app asks for reduced motion,
///  * the still frame is a complete picture, never a blank or half-drawn state.
///
/// The widgets own no playback state and issue no transport commands; callers
/// pass the state they already read from [AudioPlayerService].
class PlaybackSpin extends StatefulWidget {
  const PlaybackSpin({
    super.key,
    required this.child,
    this.period = const Duration(milliseconds: 2600),
    this.playing = true,
    this.clockwise = true,
  });

  final Widget child;

  /// One full revolution. Tape reels are slow on purpose; anything faster reads
  /// as a loading spinner rather than a mechanism.
  final Duration period;
  final bool playing;
  final bool clockwise;

  @override
  State<PlaybackSpin> createState() => _PlaybackSpinState();
}

class _PlaybackSpinState extends State<PlaybackSpin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: widget.period);
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = BeatBossMotion.reduce(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant PlaybackSpin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) _clock.duration = widget.period;
    _sync();
  }

  void _sync() {
    final run = widget.playing && !_reduce;
    if (run && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!run && _clock.isAnimating) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduce) return widget.child;
    return AnimatedBuilder(
      animation: _clock,
      child: widget.child,
      builder: (context, child) => Transform.rotate(
        angle: _clock.value * 2 * math.pi * (widget.clockwise ? 1 : -1),
        child: child,
      ),
    );
  }
}

/// A single line travelling across a surface, used for scan lines and tape
/// heads. At rest it parks at [restAt] so the surface still reads as complete.
class PlaybackSweep extends StatefulWidget {
  const PlaybackSweep({
    super.key,
    required this.builder,
    this.period = const Duration(milliseconds: 3400),
    this.playing = true,
    this.restAt = .5,
  });

  final Widget Function(BuildContext context, double phase) builder;
  final Duration period;
  final bool playing;
  final double restAt;

  @override
  State<PlaybackSweep> createState() => _PlaybackSweepState();
}

class _PlaybackSweepState extends State<PlaybackSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: widget.period);
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = BeatBossMotion.reduce(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant PlaybackSweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) _clock.duration = widget.period;
    _sync();
  }

  void _sync() {
    final run = widget.playing && !_reduce;
    if (run && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!run && _clock.isAnimating) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _reduce || !widget.playing;
    if (still) return widget.builder(context, widget.restAt);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) => widget.builder(context, _clock.value),
    );
  }
}

/// A slow breath for "this is live" cues. Periods under 1.2 s read as flashing,
/// so the minimum is enforced instead of left to each call site.
class PlaybackPulse extends StatefulWidget {
  const PlaybackPulse({
    super.key,
    required this.builder,
    this.period = const Duration(milliseconds: 2400),
    this.playing = true,
  }) : assert(period >= const Duration(milliseconds: 1200),
            'A pulse faster than 1.2 s reads as flashing.');

  final Widget Function(BuildContext context, double amount) builder;
  final Duration period;
  final bool playing;

  @override
  State<PlaybackPulse> createState() => _PlaybackPulseState();
}

class _PlaybackPulseState extends State<PlaybackPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: widget.period);
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = BeatBossMotion.reduce(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant PlaybackPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) _clock.duration = widget.period;
    _sync();
  }

  void _sync() {
    final run = widget.playing && !_reduce;
    if (run && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!run && _clock.isAnimating) {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduce || !widget.playing) return widget.builder(context, .35);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) => widget.builder(
        context,
        .5 - .5 * math.cos(_clock.value * 2 * math.pi),
      ),
    );
  }
}

/// Theme-surface transition length. Zero under reduced motion so no surface
/// cross-fades or slides when the system asks it to stop.
Duration themeTransition(
  BuildContext context, [
  Duration base = const Duration(milliseconds: 180),
]) =>
    BeatBossMotion.reduce(context) ? Duration.zero : base;
