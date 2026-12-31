import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

/// Retro Analog identity: warm paper labels, a brushed-metal chassis, printed
/// type and physical dial cues.
///
/// Registration contract for the integrator (workstream 1 owns the enum and the
/// shared switches):
///  * stable storage id [storageId], never renumbered,
///  * [defaultCoverRadius] and [defaultAccent] for the `AppUiStyle` record,
///  * [buildTheme] for `AppTheme._buildDarkTheme` / `_buildLightTheme`,
///  * [scaffoldBackground], [sidebarBackground] and [cardBackground] for
///    `AppTheme.shellBackground`, `.sidebarBackground` and `.cardBackground`,
///  * [panelTint] and [panelTintStrength] for `AppTheme.previewPalette`.
abstract final class RetroAnalogTheme {
  /// Persisted with the profile; never rename or renumber.
  static const String storageId = 'retroAnalog';
  static const double defaultCoverRadius = 6;

  /// Warm amber, close to a backlit tuner scale rather than a brand colour.
  static const Color defaultAccent = Color(0xFFE0762A);

  // --- surfaces -----------------------------------------------------------
  static Color scaffoldBackground(bool isDark) =>
      isDark ? const Color(0xFF17120D) : const Color(0xFFEFE2C9);

  static Color sidebarBackground(bool isDark) =>
      isDark ? const Color(0xFF1C1610) : const Color(0xFFF6EBD6);

  static Color cardBackground(bool isDark) =>
      isDark ? const Color(0xFF221A12) : const Color(0xFFFAF1DF);

  static Color surfaceRaised(bool isDark) =>
      isDark ? const Color(0xFF2C2218) : const Color(0xFFE6D5B6);

  /// Paper stock for label strips and the cassette plate.
  static Color paper(bool isDark) =>
      isDark ? const Color(0xFFF2E3C8) : const Color(0xFFFFF8EA);

  static Color paperInk(bool isDark) =>
      isDark ? const Color(0xFF241B12) : const Color(0xFF2A2018);

  static Color metal(bool isDark) =>
      isDark ? const Color(0xFF8E7A61) : const Color(0xFF9C8663);

  static Color rule(bool isDark) =>
      isDark ? const Color(0xFF3A2C20) : const Color(0xFFD3BE9B);

  static Color mutedText(bool isDark) =>
      isDark ? const Color(0xFFB6A489) : const Color(0xFF6B5942);

  /// Dark glass of the cassette tape window.
  static Color tapeWindow(bool isDark) =>
      isDark ? const Color(0xFF0E0A06) : const Color(0xFF3A2E22);

  /// Secondary printed colour, used for the "SIDE A" plate and counter digits.
  static Color tapeGreen(bool isDark) =>
      isDark ? const Color(0xFF7E9B7B) : const Color(0xFF4C6B49);

  // --- status roles ------------------------------------------------------
  // Every theme owns these, so a warning never borrows the accent and a
  // destructive action never reads as decorative. State is also carried by an
  // icon or a word at the call site; colour is never the only signal.
  static Color success(bool isDark) =>
      isDark ? const Color(0xFF7FA37A) : const Color(0xFF3E6B3A);

  static Color warning(bool isDark) =>
      isDark ? const Color(0xFFC79A3E) : const Color(0xFF8A5B12);

  static Color destructive(bool isDark) =>
      isDark ? const Color(0xFFB8422A) : const Color(0xFF8E2718);

  static Color focus(bool isDark) => defaultAccent;

  static Color disabled(bool isDark) => mutedText(isDark).withValues(alpha: .45);

  /// Tint used by gallery previews so the style is recognisable before it is
  /// applied. Kept low-strength: this identity is paper, not gradient.
  static Color panelTint(bool isDark) => defaultAccent;
  static const double panelTintStrength = .10;

  // --- type ---------------------------------------------------------------
  static const String displayFamily = 'Fraunces';
  static const List<String> displayFallback = [
    'Fraunces',
    'Georgia',
    'Times New Roman',
    'serif',
  ];

  static const String labelFamily = 'SpaceMono';
  static const List<String> labelFallback = [
    'SpaceMono',
    'JetBrains Mono',
    'SF Mono',
    'Menlo',
    'monospace',
  ];

  /// Sleeve and plate headings.
  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0,
    Color? color,
    FontStyle fontStyle = FontStyle.normal,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: displayFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      height: 1.14,
      color: color ?? (isDark ? const Color(0xFFF7EAD2) : const Color(0xFF2A2018)),
    );
  }

  /// Printed strip captions: "SIDE A", "TRACK LIST", section labels.
  static TextStyle labelStyle({
    required bool isDark,
    double fontSize = 10.5,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 1.1,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: labelFamily,
      fontFamilyFallback: labelFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.2,
      color: color ?? paperInk(isDark),
    );
  }

  /// Counter and timecode numerals.
  static TextStyle valueStyle({
    required bool isDark,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: labelFamily,
      fontFamilyFallback: labelFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: .6,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color ?? mutedText(isDark),
    );
  }

  // --- geometry -----------------------------------------------------------
  static const double radius = 6;
  static const double borderWidth = 1.4;
  static const double stripHeight = 22;

  static BorderRadius get borderRadius => BorderRadius.circular(radius);

  /// A printed label strip: paper fill, hairline rule, tiny printed caption.
  static BoxDecoration labelStrip(bool isDark, {Color? ink, double? width}) =>
      BoxDecoration(
        color: paper(isDark),
        borderRadius: borderRadius,
        border: Border.all(color: ink ?? rule(isDark), width: width ?? 1),
      );

  static ThemeData buildTheme({
    required bool isDark,
    required Color accent,
    String? fontFamily,
  }) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final scaffoldBg = scaffoldBackground(isDark);
    final cardBg = cardBackground(isDark);
    final ruleCol = rule(isDark);
    final fg = isDark ? const Color(0xFFF7EAD2) : const Color(0xFF2A2018);
    final muted = mutedText(isDark);
    final custom = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;

    final colorScheme = (isDark
            ? ColorScheme.dark(
                primary: accent,
                onPrimary: const Color(0xFF1A1209),
                secondary: tapeGreen(isDark),
                onSecondary: const Color(0xFF10160F),
                surface: cardBg,
                onSurface: fg,
              )
            : ColorScheme.light(
                primary: accent,
                onPrimary: const Color(0xFFFFF6E8),
                secondary: tapeGreen(isDark),
                onSecondary: const Color(0xFFF3F7F1),
                surface: cardBg,
                onSurface: fg,
              ))
        .copyWith(
          outline: ruleCol,
          tertiary: warning(isDark),
          onTertiary: const Color(0xFF1A1209),
          error: destructive(isDark),
        );

    final baseText =
        (isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
            .apply(fontFamily: custom ?? displayFamily);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: custom ?? displayFamily,
      textTheme: baseText.copyWith(
        displayLarge: displayStyle(isDark: isDark, fontSize: 34),
        displayMedium: displayStyle(isDark: isDark, fontSize: 29),
        headlineLarge: displayStyle(isDark: isDark, fontSize: 25),
        headlineMedium: displayStyle(isDark: isDark, fontSize: 21),
        titleLarge: displayStyle(isDark: isDark, fontSize: 18),
        titleMedium: displayStyle(isDark: isDark, fontSize: 15.5),
        bodyLarge: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 14.5,
          height: 1.34,
          color: fg,
        ),
        bodyMedium: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 13,
          height: 1.34,
          color: muted,
        ),
        bodySmall: valueStyle(isDark: isDark, fontSize: 11.5, color: muted),
        labelSmall: labelStyle(isDark: isDark, color: muted),
      ),
      primaryColor: accent,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: colorScheme,
      focusColor: focus(isDark).withValues(alpha: .28),
      disabledColor: disabled(isDark),
      hoverColor: accent.withValues(alpha: .08),
      splashColor: accent.withValues(alpha: .10),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: displayStyle(isDark: isDark, fontSize: 21),
        iconTheme: IconThemeData(color: fg),
        actionsIconTheme: IconThemeData(color: muted),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: ruleCol, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: ruleCol, thickness: 1, space: 1),
      dividerColor: ruleCol,
      iconTheme: IconThemeData(color: fg),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: ruleCol,
        thumbColor: paper(isDark),
        overlayColor: accent.withValues(alpha: .16),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : paper(isDark)),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? accent.withValues(alpha: .28)
                : surfaceRaised(isDark)),
        trackOutlineColor: WidgetStatePropertyAll(ruleCol),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
        side: BorderSide(color: ruleCol, width: 1),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: paper(isDark),
        selectedColor: accent.withValues(alpha: .22),
        side: BorderSide(color: ruleCol, width: 1),
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
        labelStyle: labelStyle(isDark: isDark),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: ruleCol, width: borderWidth),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: ruleCol, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: ruleCol, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: accent, width: borderWidth),
        ),
        hintStyle: valueStyle(isDark: isDark, color: muted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: ruleCol, width: borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(radius)),
          side: BorderSide(color: ruleCol, width: borderWidth),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised(isDark),
        contentTextStyle: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 13.5,
          color: fg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: ruleCol, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
