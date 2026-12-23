import 'package:flutter/material.dart';

/// Shared visual tokens for the optional reference-inspired presets.
abstract final class ReferenceTheme {
  static const ink = Color(0xFF181719);
  static const mint = Color(0xFFA8E2B1);
  static const lime = Color(0xFFD6F967);
  static const ice = Color(0xFFBDDFE4);
  static const blush = Color(0xFFECC0BD);
  static const blushCard = Color(0xFFF1D2CD);
  static const lavender = Color(0xFFB39BFA);
  static const night = Color(0xFF101512);
  static const nightPanel = Color(0xFF2A3A30);

  /// A rotated phone is still a phone even when its width crosses the
  /// desktop breakpoint. Desktop windows and tablets keep their sidebar.
  static bool usesPhoneDock(TargetPlatform platform, Size size) =>
      (platform == TargetPlatform.iOS || platform == TargetPlatform.android) &&
      size.shortestSide < 600;

  static BoxDecoration outline({
    Color color = Colors.white,
    double radius = 18,
    double depth = 4,
  }) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: ink, width: 2),
        boxShadow: depth == 0
            ? const []
            : [BoxShadow(color: ink, offset: Offset(depth, depth))],
      );
}
