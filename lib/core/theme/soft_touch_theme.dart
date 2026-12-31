import 'package:flutter/material.dart';

import 'soft_controls.dart';

/// Soft Touch: warm neutral panels, generous whitespace, muted accents.
///
/// Editorial composition with a rounded, calm type scale. Every surface is a
/// soft panel: a 1px warm border and one wide low-opacity shadow instead of
/// material elevation. Pressed states slide and settle tonally, never bounce.
///
/// Measured contrast (WCAG 2.1, see docs/redesign/streams/SOFT_THEMES.md):
/// ink on every surface 12.7:1 or better, secondary text 4.9:1 or better in
/// both appearances, control outlines 3.5:1 or better.
abstract final class SoftTouchTheme {
  static const String label = 'Soft Touch';
  static const String storageId = 'softTouch';

  static const double radius = 22;
  static const double cardRadius = 26;
  static const double sheetRadius = 30;
  static const double pillRadius = 999;
  static const double gap = 30;
  static const double sectionGap = 34;

  static const List<String> roundedFallback = <String>[
    'SF Pro Rounded',
    'Avenir Next',
    'Nunito',
    'Quicksand',
  ];

  static const SoftTouchPalette light = SoftTouchPalette(
    canvas: Color(0xFFFAF6F1),
    panel: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFDFA),
    sunken: Color(0xFFF2ECE4),
    ink: Color(0xFF2B2622),
    secondary: Color(0xFF6E6459),
    separator: Color(0xFFE7DDD2),
    control: Color(0xFF8C8073),
    success: Color(0xFF2F6B4A),
    warning: Color(0xFF8A4E12),
    danger: Color(0xFFB3402F),
  );

  static const SoftTouchPalette dark = SoftTouchPalette(
    canvas: Color(0xFF1B1815),
    panel: Color(0xFF262220),
    raised: Color(0xFF302B27),
    sunken: Color(0xFF15120F),
    ink: Color(0xFFF5EFE8),
    secondary: Color(0xFFBEB2A5),
    separator: Color(0xFF3B3531),
    control: Color(0xFF8A8076),
    success: Color(0xFF9BD4B3),
    warning: Color(0xFFF0BE7C),
    danger: Color(0xFFF0A196),
  );

  static SoftTouchPalette palette(bool isDark) => isDark ? dark : light;

  static Color scaffoldBackground(bool isDark) => palette(isDark).canvas;

  static Color sidebarBackground(bool isDark) => palette(isDark).canvas;

  static Color cardBackground(bool isDark) => palette(isDark).panel;

  static Color raisedBackground(bool isDark) => palette(isDark).raised;

  static Color border(bool isDark) => palette(isDark).separator;

  static Color controlBorder(bool isDark) => palette(isDark).control;

  static Color mutedText(bool isDark) => palette(isDark).secondary;

  /// Accent that stays legible as text on the warm canvas.
  static Color accentText(bool isDark, Color accent) =>
      SoftContrast.ensure(accent, palette(isDark).canvas);

  /// Accent that stays legible as a 2px selected outline or focus ring.
  static Color accentOutline(bool isDark, Color accent) =>
      SoftContrast.ensure(accent, palette(isDark).canvas, min: SoftContrast.ui);

  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 30,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double letterSpacing = -.2,
    double height = 1.18,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: height,
        fontFamilyFallback: roundedFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle titleStyle({
    required bool isDark,
    double fontSize = 17,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double letterSpacing = -.1,
    double height = 1.3,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: height,
        fontFamilyFallback: roundedFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle bodyStyle({
    required bool isDark,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.5,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        fontFamilyFallback: roundedFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle eyebrowStyle({required bool isDark, Color? color}) =>
      TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.7,
        height: 1.2,
        fontFamilyFallback: roundedFallback,
        color: color ?? palette(isDark).secondary,
      );

  /// Rest/hover/pressed/selected look for any soft surface.
  static SoftPressStyle pressStyle({
    required bool isDark,
    required Color accent,
    bool selected = false,
    bool highContrast = false,
    double? cornerRadius,
    Color? fill,
  }) {
    final p = palette(isDark);
    final base = fill ?? p.panel;
    final pressedFill =
        SoftContrast.mix(p.ink, base, isDark ? .10 : .05);
    final selectedFill = SoftContrast.mix(accent, base, isDark ? .18 : .10);
    final outline = accentOutline(isDark, accent);
    if (highContrast) {
      return SoftPressStyle(
        fill: base,
        pressedFill: SoftContrast.mix(p.ink, base, .18),
        selectedFill: selectedFill,
        border: p.control,
        pressedBorder: p.ink,
        selectedBorder: p.ink,
        radius: cornerRadius ?? radius,
        borderWidth: 1.5,
        pressScale: 1,
        pressOffset: 0,
      );
    }
    return SoftPressStyle(
      fill: base,
      pressedFill: pressedFill,
      selectedFill: selectedFill,
      border: p.separator,
      pressedBorder: SoftContrast.mix(p.ink, base, .22),
      selectedBorder: outline,
      radius: cornerRadius ?? radius,
      restShadow: <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .34 : .06),
          blurRadius: 22,
          spreadRadius: -4,
          offset: const Offset(0, 10),
        ),
      ],
      pressedShadow: <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .24 : .04),
          blurRadius: 10,
          spreadRadius: -6,
          offset: const Offset(0, 4),
        ),
      ],
      pressScale: .986,
      pressOffset: 1,
    );
  }

  static ThemeData buildTheme({
    required bool isDark,
    required Color accent,
    String? fontFamily,
  }) {
    final p = palette(isDark);
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final custom = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;
    final onAccent = SoftContrast.on(accent);
    final accentOnSurface = accentText(isDark, accent);
    final outline = accentOutline(isDark, accent);

    final colorScheme = (isDark
            ? const ColorScheme.dark()
            : const ColorScheme.light())
        .copyWith(
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: SoftContrast.mix(accent, p.canvas, .16),
      onPrimaryContainer: accentOnSurface,
      secondary: accentOnSurface,
      onSecondary: p.canvas,
      secondaryContainer: SoftContrast.mix(accent, p.canvas, .10),
      onSecondaryContainer: accentOnSurface,
      tertiary: p.success,
      onTertiary: SoftContrast.on(p.success),
      error: p.danger,
      onError: SoftContrast.on(p.danger),
      surface: p.panel,
      onSurface: p.ink,
      onSurfaceVariant: p.secondary,
      surfaceContainerLowest: p.canvas,
      surfaceContainerLow: p.raised,
      surfaceContainer: p.panel,
      surfaceContainerHigh: p.sunken,
      surfaceContainerHighest: p.sunken,
      outline: p.control,
      outlineVariant: p.separator,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final baseText =
        (isDark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
      fontFamily: custom,
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    final textTheme = baseText.copyWith(
      displayLarge: displayStyle(isDark: isDark, fontSize: 34),
      displayMedium: displayStyle(isDark: isDark, fontSize: 30),
      displaySmall: displayStyle(isDark: isDark, fontSize: 26),
      headlineMedium: displayStyle(isDark: isDark, fontSize: 22),
      headlineSmall: displayStyle(isDark: isDark, fontSize: 20),
      titleLarge: titleStyle(isDark: isDark, fontSize: 19),
      titleMedium: titleStyle(isDark: isDark, fontSize: 17),
      titleSmall: titleStyle(
        isDark: isDark,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: bodyStyle(isDark: isDark, fontSize: 16),
      bodyMedium: bodyStyle(isDark: isDark, fontSize: 15),
      bodySmall: bodyStyle(
        isDark: isDark,
        fontSize: 13,
        color: p.secondary,
        height: 1.4,
      ),
      labelLarge: titleStyle(
        isDark: isDark,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: bodyStyle(
        isDark: isDark,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: p.secondary,
        height: 1.3,
      ),
      labelSmall: eyebrowStyle(isDark: isDark),
    );

    final panelShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      side: BorderSide(color: p.separator),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: custom,
      colorScheme: colorScheme,
      textTheme: textTheme,
      primaryColor: accent,
      canvasColor: p.panel,
      scaffoldBackgroundColor: p.canvas,
      splashColor: SoftContrast.mix(accent, p.panel, .10),
      highlightColor: SoftContrast.mix(p.ink, p.panel, .05),
      hoverColor: SoftContrast.mix(p.ink, p.panel, .04),
      focusColor: SoftContrast.mix(accent, p.panel, .14),
      dividerColor: p.separator,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: displayStyle(isDark: isDark, fontSize: 20),
        iconTheme: IconThemeData(color: p.ink, size: 22),
        actionsIconTheme: IconThemeData(color: p.secondary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: panelShape,
      ),
      dividerTheme: DividerThemeData(
        color: p.separator,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.secondary,
        textColor: p.ink,
        titleTextStyle: titleStyle(isDark: isDark, fontSize: 16),
        subtitleTextStyle: bodyStyle(
          isDark: isDark,
          fontSize: 13.5,
          color: p.secondary,
          height: 1.35,
        ),
        selectedColor: accentOnSurface,
        selectedTileColor: SoftContrast.mix(accent, p.panel, .10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      iconTheme: IconThemeData(color: p.ink, size: 22),
      primaryIconTheme: IconThemeData(color: p.ink, size: 22),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.secondary.withValues(alpha: .5);
            }
            if (states.contains(WidgetState.selected)) return accentOnSurface;
            return p.ink;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return SoftContrast.mix(accent, p.panel, .16);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return SoftContrast.mix(p.ink, p.panel, .06);
            }
            return null;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(pillRadius),
            ),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: p.sunken,
          disabledForegroundColor: p.secondary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: titleStyle(isDark: isDark, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(pillRadius),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed)
                  ? SoftContrast.mix(onAccent, accent, .18)
                  : null),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.panel,
          foregroundColor: p.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: titleStyle(isDark: isDark, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(pillRadius),
            side: BorderSide(color: p.separator),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed)
                  ? SoftContrast.mix(p.ink, p.panel, .08)
                  : null),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentOnSurface,
          side: BorderSide(color: outline, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: titleStyle(isDark: isDark, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(pillRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentOnSurface,
          textStyle: titleStyle(isDark: isDark, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(pillRadius),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.secondary;
          return states.contains(WidgetState.selected) ? onAccent : p.panel;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.sunken;
          return states.contains(WidgetState.selected)
              ? accent
              : SoftContrast.mix(p.ink, p.panel, .10);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.transparent
                : p.control),
        trackOutlineWidth: const WidgetStatePropertyAll(1),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : Colors.transparent),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide(color: p.control, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : p.control),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.raised,
        selectedColor: SoftContrast.mix(accent, p.panel, .14),
        disabledColor: p.sunken,
        labelStyle: bodyStyle(
          isDark: isDark,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.25,
        ),
        secondaryLabelStyle: bodyStyle(
          isDark: isDark,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: accentOnSurface,
          height: 1.25,
        ),
        side: BorderSide(color: p.separator),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillRadius),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: SoftContrast.mix(p.ink, p.panel, .10),
        disabledActiveTrackColor: p.secondary,
        thumbColor: p.panel,
        overlayColor: SoftContrast.mix(accent, p.panel, .16),
        trackHeight: 6,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: SoftThumbShape(
          fill: p.panel,
          ring: p.ink,
          radius: 8,
          pressedRadius: 9.5,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: SoftContrast.mix(p.ink, p.panel, .10),
        circularTrackColor: SoftContrast.mix(p.ink, p.panel, .10),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        hintStyle: bodyStyle(isDark: isDark, fontSize: 14.5, color: p.secondary),
        labelStyle: bodyStyle(isDark: isDark, fontSize: 14.5, color: p.secondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.control),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.control),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: outline, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(sheetRadius),
          side: BorderSide(color: p.separator),
        ),
        titleTextStyle: displayStyle(isDark: isDark, fontSize: 20),
        contentTextStyle: bodyStyle(isDark: isDark, fontSize: 15),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.panel,
        modalBackgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SoftTouchTheme.sheetRadius),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: bodyStyle(isDark: isDark, fontSize: 14.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.separator),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.raised,
        contentTextStyle: bodyStyle(isDark: isDark, fontSize: 14),
        actionTextColor: accentOnSurface,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.separator),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: bodyStyle(
          isDark: isDark,
          fontSize: 12.5,
          color: p.canvas,
          height: 1.3,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        indicatorColor: SoftContrast.mix(accent, p.panel, .16),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => bodyStyle(
              isDark: isDark,
              fontSize: 11.5,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? accentOnSurface
                  : p.secondary,
              height: 1.2,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              size: 24,
              color: states.contains(WidgetState.selected)
                  ? accentOnSurface
                  : p.secondary,
            )),
      ),
    );
  }
}

/// One appearance of the Soft Touch palette.
@immutable
class SoftTouchPalette {
  const SoftTouchPalette({
    required this.canvas,
    required this.panel,
    required this.raised,
    required this.sunken,
    required this.ink,
    required this.secondary,
    required this.separator,
    required this.control,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color canvas;
  final Color panel;
  final Color raised;
  final Color sunken;
  final Color ink;
  final Color secondary;
  final Color separator;
  final Color control;
  final Color success;
  final Color warning;
  final Color danger;
}
