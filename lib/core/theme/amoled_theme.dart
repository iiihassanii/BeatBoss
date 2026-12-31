import 'package:flutter/material.dart';

/// AMOLED Black visual identity.
///
/// A true-black canvas (#000000) with no raised panels, hairline separators
/// instead of borders, quiet secondary type and one restrained accent. The
/// composition is Minimal: a single hero block followed by plain rows, and
/// motion is a quiet fade.
///
/// Tokens are resolved per brightness so the same identity reads in light mode
/// without a second palette. Callers pass an accent; [resolveAccent] keeps it
/// readable against the resolved canvas.
abstract final class AmoledTheme {
  static const double radius = 12.0;
  static const double radiusSmall = 8.0;
  static const double hairline = 1.0;

  /// Cool, low-saturation accent: visible on pure black, never glowing.
  static const Color defaultAccent = Color(0xFF64D2FF);

  static Color scaffoldBackground(bool isDark) =>
      isDark ? const Color(0xFF000000) : const Color(0xFFF7F7F8);

  static Color sidebarBackground(bool isDark) =>
      isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  static Color cardBackground(bool isDark) =>
      isDark ? const Color(0xFF050505) : const Color(0xFFFFFFFF);

  static Color surfaceRaised(bool isDark) =>
      isDark ? const Color(0xFF0C0C0C) : const Color(0xFFEFEFF2);

  /// Hairline separator colour. AMOLED Black draws structure with 1px lines
  /// rather than borders or elevation.
  static Color separator(bool isDark) =>
      isDark ? const Color(0xFF1C1C1E) : const Color(0xFFE2E2E6);

  static Color mutedText(bool isDark) =>
      isDark ? const Color(0xFFA1A1A6) : const Color(0xFF5E5E64);

  static Color ink(bool isDark) => isDark ? Colors.white : Colors.black;

  /// Keep the chosen hue while staying legible on the resolved canvas.
  static Color resolveAccent(Color accent, bool isDark) {
    final target = isDark ? Colors.white : Colors.black;
    final bg = scaffoldBackground(isDark).computeLuminance();
    var candidate = accent;
    for (var step = 0; step <= 10; step++) {
      candidate = Color.lerp(accent, target, step / 10)!;
      final fg = candidate.computeLuminance();
      final ratio = fg > bg ? (fg + .05) / (bg + .05) : (bg + .05) / (fg + .05);
      if (ratio >= 4.5) return candidate;
    }
    return candidate;
  }

  /// Sentence-case display type: wide enough for mixed Arabic and Latin names,
  /// tight enough to read as a heading rather than a label.
  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = -0.2,
    double height = 1.18,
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

  /// Secondary type stays readable: 13px at 1.45 line height, never below the
  /// muted floor.
  static TextStyle bodyStyle({
    required bool isDark,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    double letterSpacing = 0,
    double height = 1.45,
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
    final line = separator(isDark);
    final fg = ink(isDark);
    final muted = mutedText(isDark);
    final resolved = resolveAccent(accent, isDark);
    final onAccent =
        resolved.computeLuminance() > .45 ? Colors.black : Colors.white;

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
            isDark: isDark, fontSize: 34, fontFamily: customFamily),
        displayMedium: displayStyle(
            isDark: isDark, fontSize: 28, fontFamily: customFamily),
        headlineLarge: displayStyle(
            isDark: isDark, fontSize: 24, fontFamily: customFamily),
        headlineMedium: displayStyle(
            isDark: isDark, fontSize: 20, fontFamily: customFamily),
        titleLarge: displayStyle(
            isDark: isDark,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            fontFamily: customFamily),
        titleMedium: displayStyle(
            isDark: isDark,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.3,
            fontFamily: customFamily),
        bodyLarge: bodyStyle(
            isDark: isDark,
            fontSize: 15,
            color: fg,
            fontFamily: customFamily),
        bodyMedium: bodyStyle(
            isDark: isDark, fontSize: 13, color: muted, fontFamily: customFamily),
        bodySmall: bodyStyle(
            isDark: isDark, fontSize: 12, color: muted, fontFamily: customFamily),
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
            isDark: isDark,
            fontSize: 20,
            fontFamily: customFamily),
        iconTheme: IconThemeData(color: fg),
        actionsIconTheme: IconThemeData(color: fg),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line, width: hairline),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: hairline, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        textColor: fg,
        titleTextStyle: displayStyle(
            isDark: isDark,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            height: 1.3,
            fontFamily: customFamily),
        subtitleTextStyle: bodyStyle(
            isDark: isDark, fontSize: 12.5, fontFamily: customFamily),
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
        trackOutlineWidth: const WidgetStatePropertyAll(hairline),
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: line, width: hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceRaised(isDark),
        selectedColor: resolved.withValues(alpha: .18),
        side: BorderSide(color: line, width: hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        labelStyle: bodyStyle(
            isDark: isDark, fontSize: 12.5, color: fg, fontFamily: customFamily),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: resolved,
        inactiveTrackColor: line,
        thumbColor: resolved,
        overlayColor: resolved.withValues(alpha: .14),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 4.5,
          pressedElevation: 0,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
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
          side: BorderSide(color: line, width: hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: resolved),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceRaised(isDark),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: line, width: hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: line, width: hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: BorderSide(color: resolved, width: hairline),
        ),
        hintStyle: bodyStyle(
            isDark: isDark, fontSize: 13, color: muted, fontFamily: customFamily),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line, width: hairline),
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
          side: BorderSide(color: line, width: hairline),
        ),
        textStyle: bodyStyle(
            isDark: isDark, fontSize: 13, color: fg, fontFamily: customFamily),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised(isDark),
        contentTextStyle: bodyStyle(
            isDark: isDark, fontSize: 13, color: fg, fontFamily: customFamily),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          side: BorderSide(color: line, width: hairline),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
