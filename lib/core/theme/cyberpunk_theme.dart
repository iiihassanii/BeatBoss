import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

/// Cyberpunk identity: a dark instrument panel over an angular grid, notched
/// panels, bright cyan cues that mark the current state, and a single hot
/// magenta reserved for the active selection.
///
/// Registration contract for the integrator (workstream 1 owns the enum and the
/// shared switches):
///  * stable storage id [storageId], never renumbered,
///  * [defaultCoverRadius] and [defaultAccent] for the `AppUiStyle` record,
///  * [buildTheme] for `AppTheme._buildDarkTheme` / `_buildLightTheme`,
///  * [scaffoldBackground], [sidebarBackground] and [cardBackground] for
///    `AppTheme.shellBackground`, `.sidebarBackground` and `.cardBackground`,
///  * [panelTint] and [panelTintStrength] for `AppTheme.previewPalette`.
abstract final class CyberpunkTheme {
  /// Persisted with the profile; never rename or renumber.
  static const String storageId = 'cyberpunk';
  static const double defaultCoverRadius = 2;

  /// Instrument cyan. Magenta ([alert]) is an accent, never a surface.
  static const Color defaultAccent = Color(0xFF4FE3D2);
  static const Color alert = Color(0xFFFF3D8B);

  // --- surfaces -----------------------------------------------------------
  static Color scaffoldBackground(bool isDark) =>
      isDark ? const Color(0xFF05060E) : const Color(0xFFEEF1FA);

  static Color sidebarBackground(bool isDark) =>
      isDark ? const Color(0xFF080A18) : const Color(0xFFF7F9FF);

  static Color cardBackground(bool isDark) =>
      isDark ? const Color(0xFF0D0F22) : const Color(0xFFFFFFFF);

  static Color surfaceRaised(bool isDark) =>
      isDark ? const Color(0xFF141736) : const Color(0xFFE4E9F8);

  /// Grid and panel hairlines.
  static Color grid(bool isDark) =>
      isDark ? const Color(0xFF232A5C) : const Color(0xFFC9D2EC);

  static Color mutedText(bool isDark) =>
      isDark ? const Color(0xFF8E97C4) : const Color(0xFF5A6484);

  static Color bodyText(bool isDark) =>
      isDark ? const Color(0xFFE9EEFF) : const Color(0xFF0B0D1C);

  // --- status roles ------------------------------------------------------
  // Every theme owns these. Magenta stays the destructive and alert colour so a
  // danger state is never mistaken for the cyan "live" cue; state is also
  // carried by an icon or a word at the call site.
  static Color success(bool isDark) =>
      isDark ? const Color(0xFF4FD08A) : const Color(0xFF16704A);

  static Color warning(bool isDark) =>
      isDark ? const Color(0xFFF2C14E) : const Color(0xFF8A6410);

  static Color destructive(bool isDark) =>
      isDark ? alert : const Color(0xFFB0124F);

  static Color focus(bool isDark) => defaultAccent;

  static Color disabled(bool isDark) => mutedText(isDark).withValues(alpha: .42);

  /// Tint used by gallery previews. The identity is the grid, so the tint stays
  /// low and the cyan only edges it.
  static Color panelTint(bool isDark) => defaultAccent;
  static const double panelTintStrength = .12;

  // --- type ---------------------------------------------------------------
  static const String displayFamily = 'SpaceMono';
  static const List<String> monoFallback = [
    'SpaceMono',
    'JetBrains Mono',
    'SF Mono',
    'Menlo',
    'monospace',
  ];

  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 1.4,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: monoFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.16,
      color: color ?? bodyText(isDark),
    );
  }

  static TextStyle labelStyle({
    required bool isDark,
    double fontSize = 10,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 1.6,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: monoFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.2,
      color: color ?? mutedText(isDark),
    );
  }

  static TextStyle valueStyle({
    required bool isDark,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: monoFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: .8,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color ?? bodyText(isDark),
    );
  }

  // --- geometry -----------------------------------------------------------
  /// Notch size for panel corners. Zero for hairline frames, [cut] for panels.
  static const double cut = 12;
  static const double borderWidth = 1.4;

  /// Panel path with the top-left and bottom-right corners notched. Used for
  /// artwork frames, transport keys and section headers so the geometry reads
  /// as one system instead of a rounded card with a border.
  static Path notchPath(Rect rect, {double notch = cut}) {
    final n = notch.clamp(0.0, rect.shortestSide / 2);
    return Path()
      ..moveTo(rect.left + n, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - n)
      ..lineTo(rect.right - n, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + n)
      ..close();
  }

  static CustomClipper<Path> clipper({double notch = cut}) =>
      _NotchClipper(notch);

  /// A notched panel: fill, hairline frame and optional glow. The glow is
  /// static; anything that moves belongs to the playback-motion helpers.
  static Widget panel({
    required bool isDark,
    required Widget child,
    Color? fill,
    Color? border,
    double notch = cut,
    double borderWidth = CyberpunkTheme.borderWidth,
    Color? glow,
    double glowBlur = 18,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: glow == null
            ? null
            : [BoxShadow(color: glow, blurRadius: glowBlur, spreadRadius: 0)],
      ),
      child: ClipPath(
        clipper: _NotchClipper(notch),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill ?? cardBackground(isDark),
            border: Border.all(
              color: border ?? grid(isDark),
              width: borderWidth,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  static ThemeData buildTheme({
    required bool isDark,
    required Color accent,
    String? fontFamily,
  }) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final scaffoldBg = scaffoldBackground(isDark);
    final cardBg = cardBackground(isDark);
    final gridCol = grid(isDark);
    final fg = bodyText(isDark);
    final muted = mutedText(isDark);
    final custom = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;

    final colorScheme = (isDark
            ? ColorScheme.dark(
                primary: accent,
                onPrimary: const Color(0xFF04100F),
                secondary: alert,
                onSecondary: const Color(0xFF1A0410),
                surface: cardBg,
                onSurface: fg,
                error: alert,
              )
            : ColorScheme.light(
                primary: accent,
                onPrimary: const Color(0xFF02100E),
                secondary: alert,
                onSecondary: const Color(0xFFFFFFFF),
                surface: cardBg,
                onSurface: fg,
                error: const Color(0xFFB0124F),
              ))
        .copyWith(
          outline: gridCol,
          tertiary: warning(isDark),
          onTertiary: const Color(0xFF0B0D1C),
        );

    final baseText =
        (isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme)
            .apply(fontFamily: custom ?? displayFamily);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: custom ?? displayFamily,
      textTheme: baseText.copyWith(
        displayLarge: displayStyle(isDark: isDark, fontSize: 32),
        displayMedium: displayStyle(isDark: isDark, fontSize: 27),
        headlineLarge: displayStyle(isDark: isDark, fontSize: 23),
        headlineMedium: displayStyle(isDark: isDark, fontSize: 19),
        titleLarge: displayStyle(isDark: isDark, fontSize: 17),
        titleMedium: displayStyle(
          isDark: isDark,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          letterSpacing: .8,
        ),
        bodyLarge: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 14,
          height: 1.38,
          color: fg,
        ),
        bodyMedium: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 12.5,
          height: 1.38,
          color: muted,
        ),
        bodySmall: labelStyle(isDark: isDark, color: muted),
        labelSmall: labelStyle(isDark: isDark, color: muted),
      ),
      primaryColor: accent,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: colorScheme,
      focusColor: focus(isDark).withValues(alpha: .30),
      disabledColor: disabled(isDark),
      hoverColor: accent.withValues(alpha: .08),
      splashColor: accent.withValues(alpha: .12),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: displayStyle(isDark: isDark, fontSize: 20),
        iconTheme: IconThemeData(color: fg),
        actionsIconTheme: IconThemeData(color: muted),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          side: BorderSide(color: gridCol, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: gridCol, thickness: 1, space: 1),
      dividerColor: gridCol,
      iconTheme: IconThemeData(color: fg),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: gridCol,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: .18),
        trackShape: const RectangularSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 3),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? onAccent(accent) : muted),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? accent.withValues(alpha: .30)
                : surfaceRaised(isDark)),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : gridCol),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
        ),
        side: BorderSide(color: gridCol, width: 1),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceRaised(isDark),
        selectedColor: accent.withValues(alpha: .20),
        side: BorderSide(color: gridCol, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
        ),
        labelStyle: labelStyle(isDark: isDark, color: fg),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent(accent),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(defaultCoverRadius),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent(accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(defaultCoverRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          side: BorderSide(color: gridCol, width: borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(defaultCoverRadius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceRaised(isDark),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          borderSide: BorderSide(color: gridCol, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          borderSide: BorderSide(color: gridCol, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          borderSide: BorderSide(color: accent, width: borderWidth),
        ),
        hintStyle: labelStyle(isDark: isDark, color: muted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          side: BorderSide(color: gridCol, width: borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(2)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceRaised(isDark),
        contentTextStyle: TextStyle(
          fontFamily: custom ?? displayFamily,
          fontSize: 12.5,
          color: fg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(defaultCoverRadius),
          side: BorderSide(color: gridCol, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Readable ink on an accent fill, resolved by luminance rather than assumed.
  static Color onAccent(Color accent) =>
      accent.computeLuminance() > .45 ? const Color(0xFF04100F) : Colors.white;
}

class _NotchClipper extends CustomClipper<Path> {
  const _NotchClipper(this.notch);
  final double notch;

  @override
  Path getClip(Size size) => CyberpunkTheme.notchPath(Offset.zero & size, notch: notch);

  @override
  bool shouldReclip(_NotchClipper oldClipper) => oldClipper.notch != notch;
}
