import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Where a tap on a miniature cover began, in global logical pixels.
class NowPlayingCoverOrigin {
  const NowPlayingCoverOrigin(this.trackId, this.rect, this.radius);

  final String trackId;
  final Rect rect;
  final double radius;

  static NowPlayingCoverOrigin? capture(
      BuildContext? context, String trackId, double radius) {
    final render = context?.findRenderObject();
    if (render is! RenderBox || !render.attached || !render.hasSize)
      return null;
    final rect = MatrixUtils.transformRect(
        render.getTransformTo(null), Offset.zero & render.size);
    if (!rect.isFinite || rect.isEmpty) return null;
    return NowPlayingCoverOrigin(trackId, rect, radius);
  }
}

/// The expanded player is a modal, not a PageRoute. Grow its real artwork from
/// the actual pressed cover instead of using a Hero between incompatible routes.
class NowPlayingCoverReveal extends StatefulWidget {
  const NowPlayingCoverReveal(
      {super.key,
      required this.origin,
      required this.targetKey,
      required this.poster,
      required this.child});

  final NowPlayingCoverOrigin origin;
  final GlobalKey targetKey;
  final Widget Function(Size size) poster;
  final Widget child;

  @override
  State<NowPlayingCoverReveal> createState() => _NowPlayingCoverRevealState();
}

class _NowPlayingCoverRevealState extends State<NowPlayingCoverReveal>
    with SingleTickerProviderStateMixin {
  final _space = GlobalKey();
  late final AnimationController _controller;
  Rect? _from;
  Rect? _to;
  var _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 335))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _finished = true);
        }
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    final origin = widget.origin;
    final area = _space.currentContext?.findRenderObject();
    final measuredTarget = NowPlayingCoverOrigin.capture(
        widget.targetKey.currentContext, origin.trackId, 0);
    if (area is! RenderBox ||
        !area.attached ||
        measuredTarget == null ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      setState(() => _finished = true);
      return;
    }
    Rect local(Rect rect) => Rect.fromPoints(
        area.globalToLocal(rect.topLeft), area.globalToLocal(rect.bottomRight));
    setState(() {
      _from = local(origin.rect);
      _to = local(measuredTarget.rect);
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the child at index zero throughout; its player state and scroll
    // positions must survive the reveal.
    return Stack(
      key: _space,
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) => IgnorePointer(
            ignoring: !_finished,
            child: Opacity(
              opacity:
                  _finished ? 1.0 : Curves.easeOut.transform(_controller.value),
              child: child,
            ),
          ),
        ),
        if (!_finished && _from != null && _to != null)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(_controller.value);
              final rect = Rect.lerp(_from!, _to!, t)!;
              final fade = ((1 - _controller.value) / .25).clamp(0.0, 1.0);
              return Positioned.fromRect(
                rect: rect,
                child: IgnorePointer(
                    child: ExcludeSemantics(
                        child: Opacity(
                  opacity: fade,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                        lerpDouble(widget.origin.radius, 0, t)!),
                    child: widget.poster(rect.size),
                  ),
                ))),
              );
            },
          ),
      ],
    );
  }
}
