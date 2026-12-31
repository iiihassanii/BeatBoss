import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared primitives for the two soft identities: contrast math, one press
/// model with a pressed/selected/focused state for every control, and the
/// motion policy those states follow.
///
/// Soft Touch and Soft 3D own their own palettes, typography and geometry.
/// Everything here is theme-neutral so both can use it without copying a
/// pressed-state implementation.
abstract final class SoftContrast {
  /// WCAG 2.1 AA minimum for body text.
  static const double body = 4.5;

  /// WCAG 2.1 AA minimum for large text and for meaningful non-text UI
  /// (control outlines, focus rings, selected markers).
  static const double large = 3.0;
  static const double ui = 3.0;

  static double ratio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + .05) / (lo + .05);
  }

  static bool passes(Color foreground, Color background,
          [double min = body]) =>
      ratio(foreground, background) >= min;

  /// Keep the hue, move it toward the far end of the scale until it clears
  /// [min] against [background]. Used for accent labels and selected outlines
  /// so a light accent stays legible on a light surface.
  static Color ensure(Color foreground, Color background,
      {double min = body}) {
    if (ratio(foreground, background) >= min) return foreground;
    final target =
        background.computeLuminance() > .179 ? Colors.black : Colors.white;
    for (var step = 1; step <= 20; step++) {
      final candidate = Color.lerp(foreground, target, step / 20)!;
      if (ratio(candidate, background) >= min) return candidate;
    }
    return target;
  }

  /// Black or white, whichever reads better on [background].
  static Color on(Color background) =>
      ratio(Colors.black, background) >= ratio(Colors.white, background)
          ? Colors.black
          : Colors.white;

  /// [foreground] blended into [background] at [amount], returned opaque.
  static Color mix(Color foreground, Color background, double amount) =>
      Color.alphaBlend(foreground.withValues(alpha: amount), background);
}

/// Motion policy for pressed, selected and slide transitions. Reduce Motion
/// keeps every state change but removes travel and duration.
abstract final class SoftMotion {
  static const Duration press = Duration(milliseconds: 110);
  static const Duration release = Duration(milliseconds: 190);
  static const Duration slide = Duration(milliseconds: 240);
  static const Curve settle = Curves.easeOutCubic;

  static bool reduce(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  static Duration of(BuildContext context, Duration base) =>
      reduce(context) ? Duration.zero : base;
}

/// Resolved look of one pressable surface. Each theme builds these from its
/// own tokens; the widget below only animates between the supplied states.
@immutable
class SoftPressStyle {
  const SoftPressStyle({
    required this.fill,
    required this.pressedFill,
    required this.selectedFill,
    required this.border,
    required this.selectedBorder,
    required this.radius,
    this.pressedBorder,
    this.restShadow = const <BoxShadow>[],
    this.pressedShadow = const <BoxShadow>[],
    this.insetGradient,
    this.pressScale = .985,
    this.pressOffset = 0,
    this.borderWidth = 1,
  });

  final Color fill;
  final Color pressedFill;
  final Color selectedFill;
  final Color border;
  final Color? pressedBorder;
  final Color selectedBorder;
  final double radius;
  final List<BoxShadow> restShadow;
  final List<BoxShadow> pressedShadow;

  /// Drawn instead of [fill] while pressed when the identity reads as inset.
  final Gradient? insetGradient;
  final double pressScale;
  final double pressOffset;
  final double borderWidth;

  Color get resolvedPressedBorder => pressedBorder ?? border;

  SoftPressStyle copyWith({
    Color? fill,
    Color? pressedFill,
    Color? selectedFill,
    Color? border,
    Color? pressedBorder,
    Color? selectedBorder,
    double? radius,
    List<BoxShadow>? restShadow,
    List<BoxShadow>? pressedShadow,
    Gradient? insetGradient,
    double? pressScale,
    double? pressOffset,
    double? borderWidth,
  }) =>
      SoftPressStyle(
        fill: fill ?? this.fill,
        pressedFill: pressedFill ?? this.pressedFill,
        selectedFill: selectedFill ?? this.selectedFill,
        border: border ?? this.border,
        pressedBorder: pressedBorder ?? this.pressedBorder,
        selectedBorder: selectedBorder ?? this.selectedBorder,
        radius: radius ?? this.radius,
        restShadow: restShadow ?? this.restShadow,
        pressedShadow: pressedShadow ?? this.pressedShadow,
        insetGradient: insetGradient ?? this.insetGradient,
        pressScale: pressScale ?? this.pressScale,
        pressOffset: pressOffset ?? this.pressOffset,
        borderWidth: borderWidth ?? this.borderWidth,
      );
}

/// One pressable surface with visible rest, hover, focus, pressed and selected
/// states. The wrapped child never needs its own feedback.
///
/// Under Reduce Motion the surface still changes colour, outline and fill on
/// press; only the travel and the animation are removed.
class SoftPressable extends StatefulWidget {
  const SoftPressable({
    super.key,
    required this.child,
    required this.style,
    this.onTap,
    this.onLongPress,
    this.onLongPressUp,
    this.selected = false,
    this.enabled = true,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
    this.semanticHint,
    this.minTarget = 44,
    this.alignment,
  });

  final Widget child;
  final SoftPressStyle style;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onLongPressUp;
  final bool selected;
  final bool enabled;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final String? semanticHint;
  final double minTarget;
  final AlignmentGeometry? alignment;

  @override
  State<SoftPressable> createState() => _SoftPressableState();
}

class _SoftPressableState extends State<SoftPressable> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final reduce = SoftMotion.reduce(context);
    final active = widget.enabled;
    final pressed = _pressed && active;
    final highlighted = _hovered || _focused;

    final fill = !active
        ? style.fill
        : widget.selected
            ? style.selectedFill
            : pressed
                ? style.pressedFill
                : style.fill;
    final borderColor = !active
        ? style.border.withValues(alpha: .55)
        : widget.selected
            ? style.selectedBorder
            : pressed
                ? style.resolvedPressedBorder
                : highlighted
                    ? style.selectedBorder.withValues(alpha: .7)
                    : style.border;
    final shadow = reduce
        ? const <BoxShadow>[]
        : pressed
            ? style.pressedShadow
            : style.restShadow;
    final gradient = pressed && !reduce ? style.insetGradient : null;
    final duration = reduce
        ? Duration.zero
        : pressed
            ? SoftMotion.press
            : SoftMotion.release;

    final surface = AnimatedContainer(
      duration: duration,
      curve: SoftMotion.settle,
      padding: widget.padding,
      alignment: widget.alignment,
      decoration: BoxDecoration(
        color: gradient == null ? fill : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(style.radius),
        border: Border.all(
          color: borderColor,
          width: widget.selected || _focused
              ? math.max(style.borderWidth + .5, 1.5)
              : style.borderWidth,
        ),
        boxShadow: shadow,
      ),
      child: Opacity(
        opacity: active ? 1 : .55,
        child: widget.child,
      ),
    );

    final animated = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: pressed && !reduce ? style.pressOffset : 0),
      duration: duration,
      curve: SoftMotion.settle,
      builder: (context, offset, child) =>
          Transform.translate(offset: Offset(0, offset), child: child),
      child: AnimatedScale(
        scale: pressed && !reduce ? style.pressScale : 1,
        duration: duration,
        curve: SoftMotion.settle,
        child: surface,
      ),
    );

    return Semantics(
      container: true,
      button: widget.onTap != null || widget.onLongPress != null,
      enabled: active,
      selected: widget.selected,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minTarget,
          minHeight: widget.minTarget,
        ),
        child: Focus(
          canRequestFocus: active,
          onFocusChange: (value) {
            if (_focused != value) setState(() => _focused = value);
          },
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.space ||
                key == LogicalKeyboardKey.select ||
                key == LogicalKeyboardKey.numpadEnter) {
              widget.onTap?.call();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor:
                active ? SystemMouseCursors.click : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: active ? (_) => _setPressed(true) : null,
              onTapUp: active ? (_) => _setPressed(false) : null,
              onTapCancel: active ? () => _setPressed(false) : null,
              onTap: active ? widget.onTap : null,
              onLongPress: active ? widget.onLongPress : null,
              onLongPressUp: active ? widget.onLongPressUp : null,
              child: animated,
            ),
          ),
        ),
      ),
    );
  }
}

/// Slider thumb with a drawn ring so the knob keeps a 3:1 edge against the
/// active track, the inactive track and the canvas in both identities.
class SoftThumbShape extends SliderComponentShape {
  const SoftThumbShape({
    required this.fill,
    required this.ring,
    this.radius = 8,
    this.pressedRadius = 10,
    this.ringWidth = 1.5,
  });

  final Color fill;
  final Color ring;
  final double radius;
  final double pressedRadius;
  final double ringWidth;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius + ringWidth);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextPainter labelPainter,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final r = lerpDouble(radius, pressedRadius, activationAnimation.value) ??
        radius;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.fill
        ..color = fill,
    );
    canvas.drawCircle(
      center,
      r - ringWidth / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..color = ring,
    );
  }
}

/// A flat tonal separator that stays visible on both appearances without
/// competing with the theme's panels.
class SoftDivider extends StatelessWidget {
  const SoftDivider({
    super.key,
    required this.color,
    this.height = 1,
    this.indent = 0,
    this.endIndent = 0,
  });

  final Color color;
  final double height;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsetsDirectional.only(
          start: indent,
          end: endIndent,
        ),
        child: Container(height: height, color: color),
      );
}
