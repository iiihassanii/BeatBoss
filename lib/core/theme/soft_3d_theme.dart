import 'package:flutter/material.dart';

import 'soft_controls.dart';

/// Soft 3D: raised media controls with clear pressed and selected outlines.
///
/// Bento composition over a cool neutral canvas. Panels sit above the canvas
/// with a two-layer bevel (a light top-left rim and a soft bottom-right
/// shadow); pressing a control collapses the depth, pushes it one pixel and
/// draws an inset gradient, so pressed and selected read as physical states
/// rather than a colour change alone.
///
/// Reduce Motion, Reduce Transparency or High Contrast flatten the bevel to a
/// 1.5px outline with a tonal fill. Nothing becomes unreadable or unreachable.
abstract final class Soft3DTheme {
  static const String label = 'Soft 3D';
  static const String storageId = 'soft3d';

  static const double radius = 18;
  static const double cardRadius = 20;
  static const double sheetRadius = 26;
  static const double pillRadius = 14;
  static const double gap = 22;
  static const double sectionGap = 26;

  /// Resting and pressed depth in logical pixels.
  static const double depthRest = 5;
  static const double depthPressed = 1;

  static const List<String> typeFallback = <String>[
    'SF Pro Text',
    'Inter',
    'Helvetica Neue',
  ];

  static const Soft3DPalette light = Soft3DPalette(
    canvas: Color(0xFFEEF1F6),
    panel: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    sunken: Color(0xFFE3E7EF),
    ink: Color(0xFF1A1E26),
    secondary: Color(0xFF59616F),
    separator: Color(0xFFD8DDE7),
    control: Color(0xFF767F90),
    rim: Color(0xFFFFFFFF),
    shade: Color(0x29141A26),
    success: Color(0xFF1F6B45),
    warning: Color(0xFF8A4E12),
    danger: Color(0xFFB3402F),
  );

  static const Soft3DPalette dark = Soft3DPalette(
    canvas: Color(0xFF171A20),
    panel: Color(0xFF21252D),
    raised: Color(0xFF262B34),
    sunken: Color(0xFF14171C),
    ink: Color(0xFFF2F5FA),
    secondary: Color(0xFFAAB3C2),
    separator: Color(0xFF313743),
    control: Color(0xFF6E7889),
    rim: Color(0x14FFFFFF),
    shade: Color(0x8C000000),
    success: Color(0xFF9BD4B3),
    warning: Color(0xFFF0BE7C),
    danger: Color(0xFFF0A196),
  );

  static Soft3DPalette palette(bool isDark) => isDark ? dark : light;

  static Color scaffoldBackground(bool isDark) => palette(isDark).canvas;

  static Color sidebarBackground(bool isDark) => palette(isDark).canvas;

  static Color cardBackground(bool isDark) => palette(isDark).panel;

  static Color raisedBackground(bool isDark) => palette(isDark).raised;

  static Color insetBackground(bool isDark) => palette(isDark).sunken;

  static Color border(bool isDark) => palette(isDark).separator;

  static Color controlBorder(bool isDark) => palette(isDark).control;

  static Color mutedText(bool isDark) => palette(isDark).secondary;

  static Color accentText(bool isDark, Color accent) =>
      SoftContrast.ensure(accent, palette(isDark).canvas);

  static Color accentOutline(bool isDark, Color accent) =>
      SoftContrast.ensure(accent, palette(isDark).canvas, min: SoftContrast.ui);

  /// Two-layer bevel for a resting surface.
  static List<BoxShadow> raisedShadow(bool isDark, {double depth = depthRest}) {
    final p = palette(isDark);
    if (depth <= 0) return const <BoxShadow>[];
    return <BoxShadow>[
      BoxShadow(
        color: isDark ? p.rim : p.rim.withValues(alpha: .92),
        offset: const Offset(-2, -2),
        blurRadius: 4,
      ),
      BoxShadow(
        color: p.shade,
        offset: Offset(depth * .45, depth),
        blurRadius: depth * 2.1,
        spreadRadius: -1,
      ),
    ];
  }

  /// Near-flat shadow used while a control is held down.
  static List<BoxShadow> pressedShadow(bool isDark) {
    final p = palette(isDark);
    return <BoxShadow>[
      BoxShadow(
        color: p.shade.withValues(alpha: isDark ? .45 : .55),
        offset: const Offset(0, 1),
        blurRadius: 2,
      ),
    ];
  }

  /// Inset fill drawn while pressed so the surface reads as pushed in.
  static LinearGradient insetGradient(bool isDark) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const <Color>[Color(0xFF15181E), Color(0xFF232830)]
            : const <Color>[Color(0xFFE1E6EF), Color(0xFFF7F9FD)],
      );

  static TextStyle displayStyle({
    required bool isDark,
    double fontSize = 29,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double letterSpacing = -.6,
    double height = 1.12,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: height,
        fontFamilyFallback: typeFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle titleStyle({
    required bool isDark,
    double fontSize = 16.5,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double letterSpacing = -.3,
    double height = 1.24,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        height: height,
        fontFamilyFallback: typeFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle bodyStyle({
    required bool isDark,
    double fontSize = 14.5,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.38,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        fontFamilyFallback: typeFallback,
        color: color ?? palette(isDark).ink,
      );

  static TextStyle eyebrowStyle({required bool isDark, Color? color}) =>
      TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        height: 1.2,
        fontFamilyFallback: typeFallback,
        color: color ?? palette(isDark).secondary,
      );

  /// Rest/hover/pressed/selected look for any raised surface.
  static SoftPressStyle pressStyle({
    required bool isDark,
    required Color accent,
    bool selected = false,
    bool highContrast = false,
    double? cornerRadius,
    Color? fill,
  }) {
    final p = palette(isDark);
    final base = fill ?? p.raised;
    final outline = accentOutline(isDark, accent);
    if (highContrast) {
      return SoftPressStyle(
        fill: base,
        pressedFill: SoftContrast.mix(p.ink, base, .20),
        selectedFill: SoftContrast.mix(accent, base, .16),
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
      pressedFill: SoftContrast.mix(p.ink, base, isDark ? .12 : .05),
      selectedFill: SoftContrast.mix(accent, base, isDark ? .22 : .12),
      border: isDark ? p.separator : p.separator.withValues(alpha: .9),
      pressedBorder: p.control,
      selectedBorder: outline,
      radius: cornerRadius ?? radius,
      restShadow: raisedShadow(isDark),
      pressedShadow: pressedShadow(isDark),
      insetGradient: insetGradient(isDark),
      pressScale: .995,
      pressOffset: depthRest - depthPressed,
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
      primaryContainer: SoftContrast.mix(accent, p.panel, .18),
      onPrimaryContainer: accentOnSurface,
      secondary: accentOnSurface,
      onSecondary: p.canvas,
      secondaryContainer: SoftContrast.mix(accent, p.panel, .10),
      onSecondaryContainer: accentOnSurface,
      tertiary: p.success,
      onTertiary: SoftContrast.on(p.success),
      error: p.danger,
      onError: SoftContrast.on(p.danger),
      surface: p.panel,
      onSurface: p.ink,
      onSurfaceVariant: p.secondary,
      surfaceContainerLowest: p.canvas,
      surfaceContainerLow: p.sunken,
      surfaceContainer: p.panel,
      surfaceContainerHigh: p.raised,
      surfaceContainerHighest: p.raised,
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
      displayLarge: displayStyle(isDark: isDark, fontSize: 33),
      displayMedium: displayStyle(isDark: isDark, fontSize: 29),
      displaySmall: displayStyle(isDark: isDark, fontSize: 25),
      headlineMedium: displayStyle(isDark: isDark, fontSize: 21),
      headlineSmall: displayStyle(isDark: isDark, fontSize: 19),
      titleLarge: titleStyle(isDark: isDark, fontSize: 18),
      titleMedium: titleStyle(isDark: isDark, fontSize: 16.5),
      titleSmall: titleStyle(isDark: isDark, fontSize: 14),
      bodyLarge: bodyStyle(isDark: isDark, fontSize: 15.5),
      bodyMedium: bodyStyle(isDark: isDark, fontSize: 14.5),
      bodySmall: bodyStyle(
        isDark: isDark,
        fontSize: 12.5,
        color: p.secondary,
        height: 1.32,
      ),
      labelLarge: titleStyle(
        isDark: isDark,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: bodyStyle(
        isDark: isDark,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: p.secondary,
        height: 1.24,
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
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: SoftContrast.mix(p.ink, p.panel, .06),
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
        titleTextStyle: titleStyle(isDark: isDark, fontSize: 15.5),
        subtitleTextStyle: bodyStyle(
          isDark: isDark,
          fontSize: 13,
          color: p.secondary,
          height: 1.3,
        ),
        selectedColor: accentOnSurface,
        selectedTileColor: SoftContrast.mix(accent, p.panel, .12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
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
              return SoftContrast.mix(p.ink, p.panel, .14);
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
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled) ? p.sunken : accent),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled) ? p.secondary : onAccent),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0;
            return states.contains(WidgetState.pressed) ? 0 : 3;
          }),
          shadowColor: WidgetStatePropertyAll(p.shade),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          ),
          textStyle: WidgetStatePropertyAll(
            titleStyle(
              isDark: isDark,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(pillRadius),
            ),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed) ? p.sunken : p.raised),
          foregroundColor: WidgetStatePropertyAll(p.ink),
          elevation: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed) ? 0 : 3),
          shadowColor: WidgetStatePropertyAll(p.shade),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          ),
          textStyle: WidgetStatePropertyAll(
            titleStyle(isDark: isDark, fontSize: 14.5),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: p.separator)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(pillRadius),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentOnSurface,
          side: BorderSide(color: outline, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: titleStyle(isDark: isDark, fontSize: 14.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(pillRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentOnSurface,
          textStyle: titleStyle(isDark: isDark, fontSize: 14.5),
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
              : SoftContrast.mix(p.ink, p.panel, .12);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.transparent
                : p.control),
        trackOutlineWidth: const WidgetStatePropertyAll(1),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : p.raised),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide(color: p.control, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? accent : p.control),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.raised,
        selectedColor: SoftContrast.mix(accent, p.panel, .16),
        disabledColor: p.sunken,
        labelStyle: bodyStyle(
          isDark: isDark,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          height: 1.2,
        ),
        secondaryLabelStyle: bodyStyle(
          isDark: isDark,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: accentOnSurface,
          height: 1.2,
        ),
        side: BorderSide(color: p.separator),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillRadius),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: SoftContrast.mix(p.ink, p.panel, .12),
        disabledActiveTrackColor: p.secondary,
        thumbColor: p.raised,
        overlayColor: SoftContrast.mix(accent, p.panel, .16),
        trackHeight: 8,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: SoftThumbShape(
          fill: p.raised,
          ring: p.control,
          radius: 9,
          pressedRadius: 10,
          ringWidth: 2,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: SoftContrast.mix(p.ink, p.panel, .12),
        circularTrackColor: SoftContrast.mix(p.ink, p.panel, .12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        hintStyle: bodyStyle(isDark: isDark, fontSize: 14, color: p.secondary),
        labelStyle: bodyStyle(isDark: isDark, fontSize: 14, color: p.secondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.control),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.control),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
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
        titleTextStyle: displayStyle(isDark: isDark, fontSize: 19),
        contentTextStyle: bodyStyle(isDark: isDark, fontSize: 14.5),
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
            top: Radius.circular(Soft3DTheme.sheetRadius),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: bodyStyle(isDark: isDark, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.separator),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.raised,
        contentTextStyle: bodyStyle(isDark: isDark, fontSize: 13.5),
        actionTextColor: accentOnSurface,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.separator),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: bodyStyle(
          isDark: isDark,
          fontSize: 12,
          color: p.canvas,
          height: 1.25,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        indicatorColor: SoftContrast.mix(accent, p.panel, .18),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => bodyStyle(
              isDark: isDark,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? accentOnSurface
                  : p.secondary,
              height: 1.15,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              size: 23,
              color: states.contains(WidgetState.selected)
                  ? accentOnSurface
                  : p.secondary,
            )),
      ),
    );
  }
}

/// One appearance of the Soft 3D palette.
@immutable
class Soft3DPalette {
  const Soft3DPalette({
    required this.canvas,
    required this.panel,
    required this.raised,
    required this.sunken,
    required this.ink,
    required this.secondary,
    required this.separator,
    required this.control,
    required this.rim,
    required this.shade,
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

  /// Top-left highlight of the bevel.
  final Color rim;

  /// Bottom-right shadow of the bevel.
  final Color shade;
  final Color success;
  final Color warning;
  final Color danger;
}
