import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Monochrome visual identity.
///
/// No hue at all: hierarchy comes from weight, size, tracking and explicit
/// markers instead of colour. Composition is Compact and type-first, and the
/// player leads with lyrics. Selected state is always spelled out ("ON",
/// "SAVED", a leading marker) so it never depends on a tint.
///
/// An accent may still be stored per theme; [tone] converts it to a grey of the
/// same perceived lightness, so the accent control keeps working without
/// reintroducing colour.
abstract final class MonochromeTheme {
  static const double radius = 6.0;
  static const double radiusSmall = 4.0;
  static const double borderWidth = 1.0;

  /// Grayscale accent. Resolved per brightness by [tone].
  static const Color defaultAccent = Color(0xFFE6E6E6);

  static const List<String> monoFallback = [
    'SF Mono',
    'Menlo',
    'Roboto Mono',
    'Cascadia Mono',
    'Consolas',
    'monospace',
  ];

  /// Leading marker for the selected row or the current track.
  static const String marker = '\u25B8';

  static Color scaffoldBackground(bool isDark) =>
      isDark ? const Color(0xFF0B0B0B) : const Color(0xFFF2F2F2);

  static Color sidebarBackground(bool isDark) =>
      isDark ? const Color(0xFF0B0B0B) : const Color(0xFFFAFAFA);

  static Color cardBackground(bool isDark) =>
      isDark ? const Color(0xFF121212) : const Color(0xFFFFFFFF);

  static Color surfaceRaised(bool isDark) =>
      isDark ? const Color(0xFF1A1A1A) : const Color(0xFFE7E7E7);

  static Color border(bool isDark) =>
      isDark ? const Color(0xFF2E2E2E) : const Color(0xFFC9C9C9);

  static Color mutedText(bool isDark) =>
      isDark ? const Color(0xFF9A9A9A) : const Color(0xFF5C5C5C);

  static Color ink(bool isDark) => isDark ? Colors.white : Colors.black;

  /// Perceived-lightness of a colour expressed as an sRGB channel value.
  static double _encode(double linear) {
    if (linear <= 0.0031308) return linear * 12.92;
    return (1.055 * math.pow(linear, 1 / 2.4) - 0.055).toDouble();
  }

  /// Convert any accent into a grey of the same perceived lightness, clamped so
  /// it stays readable on the resolved canvas.
  static Color tone(Color accent, bool isDark) {
    final encoded = (_encode(accent.computeLuminance().clamp(0.0, 1.0)) * 255)
        .round()
        .clamp(0, 255);
    final value = isDark
        ? encoded.clamp(150, 255).toInt()
        : encoded.clamp(0, 105).toInt();
    return Color.fromARGB(255, value, value, value);
  }

  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w800,
    double letterSpacing = -0.6,
    double height = 1.12,
    Color? color,
    String? fontFamily,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: const ['PlexArabic'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color ?? ink(isDark),
    );
  }

  static TextStyle bodyStyle({
    required bool isDark,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    double letterSpacing = 0,
    double height = 1.4,
    Color? color,
    String? fontFamily,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: const ['PlexArabic'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color ?? mutedText(isDark),
    );
  }

  /// Small tracked metadata: counts, states, section indices.
  static TextStyle metaStyle({
    required bool isDark,
    double fontSize = 10.5,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 1.1,
    Color? color,
  }) {
    return TextStyle(
      fontFamilyFallback: monoFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color ?? mutedText(isDark),
    );
  }

  static ThemeData buildTheme({
    required bool isDark,
    required Color accent,
    String? fontFamily,
  }) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final customFamily = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;
    final scaffoldBg = scaffoldBackground(isDark);
    final cardBg = cardBackground(isDark);
    final line = border(isDark);
    final fg = ink(isDark);
    final muted = mutedText(isDark);
    final resolved = tone(accent, isDark);
    final onAccent = resolved.computeLuminance() > .45 ? Colors.black : Colors.white;

    final baseScheme = isDark
        ? ColorScheme.dark(
            primary: resolved,
            onPrimary: onAccent,
            secondary: resolved,
            onSecondary: onAccent,
            surface: cardBg,
            onSurface: fg,
          )
        : ColorScheme.light(
            primary: resolved,
            onPrimary: onAccent,
            secondary: resolved,
            onSecondary: onAccent,
            surface: cardBg,
            onSurface: fg,
          );
    final colorScheme = baseScheme.copyWith(
      surfaceContainerHighest: surfaceRaised(isDark),
      onSurfaceVariant: muted,
      outline: line,
    );

    final baseTextTheme =
        (isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
            .apply(
      fontFamily: customFamily,
      bodyColor: fg,
      displayColor: fg,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: customFamily,
      textTheme: baseTextTheme.copyWith(
        displayLarge: displayStyle(
            isDark: isDark, fontSize: 32, fontFamily: customFamily),
        displayMedium: displayStyle(
            isDark: isDark, fontSize: 27, fontFamily: customFamily),
        headlineLarge: displayStyle(
            isDark: isDark, fontSize: 22, fontFamily: customFamily),
        headlineMedium: displayStyle(
            isDark: isDark, fontSize: 19, fontFamily: customFamily),
        titleLarge: displayStyle(
            isDark: isDark,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            height: 1.2,
            fontFamily: customFamily),
        titleMedium: displayStyle(
            isDark: isDark,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            height: 1.25,
            fontFamily: customFamily),
        bodyLarge: bodyStyle(
            isDark: isDark, fontSize: 14.5, color: fg, fontFamily: customFamily),
        bodyMedium: bodyStyle(
            isDark: isDark, fontSize: 13, color: muted, fontFamily: customFamily),
        bodySmall: bodyStyle(
            isDark: isDark, fontSize: 11.5, color: muted, fontFamily: customFamily),
        labelSmall: metaStyle(isDark: isDark, color: muted),
      ),
      primaryColor: resolved,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: colorScheme,
      canvasColor: scaffoldBg,
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: displayStyle(
            isDark: isDark, fontSize: 18, fontFamily: customFamily),
        iconTheme: IconThemeData(color: fg),
        actionsIconTheme: IconThemeData(color: fg),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line, width: borderWidth),
        ),
      ),
      dividerTheme:
          DividerThemeData(color: line, thickness: borderWidth, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: fg,
        textColor: fg,
        titleTextStyle: displayStyle(
            isDark: isDark,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            height: 1.25,
            fontFamily: customFamily),
        subtitleTextStyle: metaStyle(isDark: isDark, color: muted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return onAccent;
          return muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return resolved;
          return surfaceRaised(isDark);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? resolved : line),
        trackOutlineWidth: const WidgetStatePropertyAll(borderWidth),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return resolved;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide(color: line, width: borderWidth),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusSmall)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: surfaceRaised(isDark),
        side: BorderSide(color: line, width: borderWidth),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        labelStyle: displayStyle(
            isDark: isDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            height: 1.2,
            fontFamily: customFamily),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: resolved,
        inactiveTrackColor: line,
        thumbColor: resolved,
        overlayColor: resolved.withValues(alpha: .12),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 3.5,
          pressedElevation: 0,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackHeight: 2.0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: resolved,
          foregroundColor: onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: resolved,
          foregroundColor: onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: line, width: borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: fg),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: line, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: line, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: fg, width: borderWidth),
        ),
        hintStyle: bodyStyle(
            isDark: isDark, fontSize: 13, color: muted, fontFamily: customFamily),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line, width: borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        modalBackgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: BorderSide(color: line, width: borderWidth),
        ),
        textStyle: displayStyle(
            isDark: isDark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            height: 1.25,
            fontFamily: customFamily),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised(isDark),
        contentTextStyle: bodyStyle(
            isDark: isDark, fontSize: 13, color: fg, fontFamily: customFamily),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: BorderSide(color: line, width: borderWidth),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Tracked, uppercase state label. Monochrome spells state out instead of
/// relying on a tint, so "ON", "SAVED" and "PLAYING" stay readable without
/// colour, in RTL and with high contrast.
class MonochromeTag extends StatelessWidget {
  const MonochromeTag(
    this.label, {
    super.key,
    this.isDark,
    this.selected = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  final String label;
  final bool? isDark;
  final bool selected;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final dark = isDark ?? Theme.of(context).brightness == Brightness.dark;
    final line = MonochromeTheme.border(dark);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: selected
            ? MonochromeTheme.surfaceRaised(dark)
            : Colors.transparent,
        border: Border.all(color: selected ? MonochromeTheme.ink(dark) : line),
        borderRadius: BorderRadius.circular(MonochromeTheme.radiusSmall),
      ),
      child: Text(
        label.toUpperCase(),
        style: MonochromeTheme.metaStyle(
          isDark: dark,
          color: selected ? MonochromeTheme.ink(dark) : MonochromeTheme.mutedText(dark),
        ),
      ),
    );
  }
}
