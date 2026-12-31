import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// One timing policy for theme transitions, queue sheets and touch feedback.
class MotionScope extends InheritedWidget {
  const MotionScope({super.key, required this.style, this.factor = 1.0, this.reduced = false, this.opaque = false, required super.child});

  final AppUiStyle style;
  final double factor;
  final bool reduced;
  final bool opaque;

  static bool opaqueSurfaces(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      (context.dependOnInheritedWidgetOfExactType<MotionScope>()?.opaque ?? false);

  static double tempo(AppUiStyle style) => switch (style) {
        AppUiStyle.beatboss => 1.0,
        AppUiStyle.aurora => 1.16,
        AppUiStyle.mornye => 1.08,
        AppUiStyle.monolith => .72,
        AppUiStyle.liquid => 1.0,
        AppUiStyle.nightGlow => 1.12,
        AppUiStyle.outlinePop => .88,
        // Mechanical and slightly slow: reels and dials settle, never snap.
        AppUiStyle.retroAnalog => .86,
        // Controlled transitions, never accelerated: no rapid flashing.
        AppUiStyle.cyberpunk => 1.0,
        // Quiet fade, nothing moves without a reason.
        AppUiStyle.amoledBlack => .84,
        // Fast fade: the hierarchy carries the change, not motion.
        AppUiStyle.monochrome => .92,
        // Gentle slide, soft settle.
        AppUiStyle.softTouch => 1.0,
        // Short spring, then flat.
        AppUiStyle.soft3d => .94,
      };

  static Duration resolve(BuildContext context, Duration base) {
    if (BeatBossMotion.reduce(context)) return Duration.zero;
    final scope = context.dependOnInheritedWidgetOfExactType<MotionScope>();
    return scope == null ? base : base * (tempo(scope.style) * scope.factor);
  }

  @override
  bool updateShouldNotify(MotionScope oldWidget) => oldWidget.style != style ||
      oldWidget.opaque != opaque || oldWidget.factor != factor || oldWidget.reduced != reduced;
}

abstract final class BeatBossMotion {
  static const lyricLine = Duration(milliseconds: 220);
  static const cover = Duration(milliseconds: 320);
  static const tab = Duration(milliseconds: 180);
  static const press = Duration(milliseconds: 90);
  static const release = Duration(milliseconds: 150);
  static const listRow = Duration(milliseconds: 200);
  static const stagger = Duration(milliseconds: 30);
  static const firstRows = 5;
  static const queueEnter = Duration(milliseconds: 290);
  static const queueExit = Duration(milliseconds: 220);
  static const completion = Duration(milliseconds: 190);
  static const settle = Curves.easeOutCubic;

  static bool reduce(BuildContext context) =>
      (context.dependOnInheritedWidgetOfExactType<MotionScope>()?.reduced ?? false) ||
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  static AnimationStyle queueStyle(BuildContext context) => reduce(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: MotionScope.resolve(context, queueEnter),
          reverseDuration: MotionScope.resolve(context, queueExit),
        );
}

/// Visual press feedback only: the wrapped control owns actions, focus, hit
/// testing, and any haptic so feedback is never sent twice.
class MotionPress extends StatefulWidget {
  const MotionPress({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<MotionPress> createState() => _MotionPressState();
}

class _MotionPressState extends State<MotionPress> {
  int? _pointer;

  void _release(int pointer) {
    if (_pointer == pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final down = _pointer != null && widget.enabled;
    final reduce = BeatBossMotion.reduce(context);
    return Listener(
      onPointerDown: (event) {
        if (_pointer == null && widget.enabled && event.buttons == 1) {
          setState(() => _pointer = event.pointer);
        }
      },
      onPointerUp: (event) => _release(event.pointer),
      onPointerCancel: (event) => _release(event.pointer),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: down ? 1.0 : 0.0),
        duration: MotionScope.resolve(
            context, down ? BeatBossMotion.press : BeatBossMotion.release),
        curve: BeatBossMotion.settle,
        child: widget.child,
        builder: (_, amount, child) => Opacity(
          opacity: 1 - amount * 0.11,
          child: Transform.scale(
            scale: reduce ? 1.0 : 1.0 - amount * 0.055,
            transformHitTests: false,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Indexed stacks build pages before they are seen. Defer entry motion until
/// the containing tab is actually visible without pausing offstage app state.
class MotionVisibility extends InheritedWidget {
  const MotionVisibility(
      {super.key, required this.active, required super.child});
  final bool active;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MotionVisibility>()?.active ??
      true;

  @override
  bool updateShouldNotify(MotionVisibility oldWidget) =>
      active != oldWidget.active;
}

/// One bounded first-entry animation per opened list. The first list of IDs
/// is captured once; scrolling, refresh, insert and reorder cannot restart it.
class FirstOpenListMotion extends StatefulWidget {
  const FirstOpenListMotion(
      {super.key, required this.ids, required this.builder});
  final List<Object> ids;
  final Widget Function(BuildContext, Widget Function(Object, Widget)) builder;

  @override
  State<FirstOpenListMotion> createState() => _FirstOpenListMotionState();
}

class _FirstOpenListMotionState extends State<FirstOpenListMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: BeatBossMotion.listRow +
        BeatBossMotion.stagger * (BeatBossMotion.firstRows - 1),
  );
  Map<Object, int>? _slots;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionVisibility.of(context) &&
        _slots == null &&
        widget.ids.isNotEmpty) {
      final first = widget.ids.take(BeatBossMotion.firstRows).toList();
      _slots = {for (var i = 0; i < first.length; i++) first[i]: i};
      if (!BeatBossMotion.reduce(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !BeatBossMotion.reduce(context)) _clock.forward();
        });
      } else {
        _clock.value = 1.0;
      }
    }
    return widget.builder(context, (id, child) {
      final slot = _slots?[id];
      if (slot == null) return child;
      final reduced = BeatBossMotion.reduce(context);
      return AnimatedBuilder(
        key: ValueKey<Object>(id),
        animation: _clock,
        child: child,
        builder: (_, child) {
          final elapsed = _clock.value * _clock.duration!.inMilliseconds;
          final t = ((elapsed - slot * BeatBossMotion.stagger.inMilliseconds) /
                  BeatBossMotion.listRow.inMilliseconds)
              .clamp(0.0, 1.0)
              .toDouble();
          final p = reduced ? 1.0 : BeatBossMotion.settle.transform(t);
          return Opacity(
            opacity: .24 + .76 * p,
            child: Transform.translate(
              offset: Offset(0, 7 * (1 - p)),
              transformHitTests: false,
              child: child,
            ),
          );
        },
      );
    });
  }
}

/// Shows true transfer completion; the opacity transition never interpolates
/// or estimates the progress value and both states occupy the same space.
class DownloadCompletionMotion extends StatelessWidget {
  const DownloadCompletionMotion(
      {super.key,
      required this.progress,
      required this.finished,
      required this.label,
      required this.failed});
  final double progress;
  final bool finished;
  final String label;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = failed ? scheme.error : scheme.primary;
    return AnimatedSwitcher(
      duration: BeatBossMotion.reduce(context)
          ? Duration.zero
          : BeatBossMotion.completion,
      switchInCurve: BeatBossMotion.settle,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, opacity) =>
          FadeTransition(opacity: opacity, child: child),
      child: SizedBox(
        key: ValueKey(finished),
        height: 58,
        child: finished
            ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(
                    failed
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    color: color,
                    size: 19),
                const SizedBox(width: 7),
                Flexible(
                    child: Text(label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w600))),
              ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0).toDouble(),
                    color: color,
                    backgroundColor: scheme.onSurface.withValues(alpha: .16)),
                if (label.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ]),
      ),
    );
  }
}
