import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/mornye_theme.dart';
import '../../core/theme/reference_theme.dart';

/// Album, playlist and settings artwork share the same clipping and edges.
class CoverFrame extends StatelessWidget {
  const CoverFrame({
    super.key,
    required this.style,
    required this.preference,
    required this.child,
    this.circle = false,
  });

  final AppUiStyle style;
  final double preference;
  final Widget child;
  final bool circle;

  // 12 is the persisted "Default" option. Explicit sharp/soft choices
  // override the style while artist portraits remain circular.
  static double radius(AppUiStyle style, double preference) {
    if (preference != 12) return preference.clamp(0.0, 24.0);
    return switch (style) {
      AppUiStyle.beatboss => 12,
      AppUiStyle.monolith => 0,
      AppUiStyle.mornye => MornyeTheme.radiusCover,
      AppUiStyle.aurora || AppUiStyle.liquid => 16,
      AppUiStyle.nightGlow => 22,
      AppUiStyle.outlinePop => 14,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final ink = theme.colorScheme.onSurface;
    final rounded = BorderRadius.circular(circle ? 1000 : radius(style, preference));
    final popInk = dark ? ReferenceTheme.lavender : ReferenceTheme.ink;
    final border = highContrast
        ? Border.all(color: ink, width: 2)
        : switch (style) {
            AppUiStyle.mornye =>
              Border.all(color: MornyeTheme.hairlineBorder(dark), width: .6),
            AppUiStyle.liquid =>
              Border.all(color: LiquidGlassTheme.hairlineBorder(dark), width: .6),
            AppUiStyle.monolith => Border.all(color: MonolithTheme.border(dark)),
            AppUiStyle.outlinePop => Border.all(color: popInk, width: 2),
            AppUiStyle.nightGlow => Border.all(color: ink.withValues(alpha: .16)),
            _ => null,
          };
    final shadow = switch (style) {
      AppUiStyle.aurora => BoxShadow(
          color: theme.colorScheme.primary.withValues(alpha: .18),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      AppUiStyle.outlinePop => BoxShadow(color: popInk, offset: const Offset(3, 3)),
      AppUiStyle.beatboss => const BoxShadow(
          color: Color(0x30000000),
          blurRadius: 8,
          offset: Offset(0, 4),
        ),
      _ => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rounded,
        boxShadow: highContrast || shadow == null ? null : [shadow],
      ),
      child: ClipRRect(
        borderRadius: rounded,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(borderRadius: rounded, border: border),
          child: child,
        ),
      ),
    );
  }
}
