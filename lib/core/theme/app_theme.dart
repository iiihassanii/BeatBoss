import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'amoled_theme.dart';
import 'aurora_theme.dart';
import 'cyberpunk_theme.dart';
import 'liquid_theme.dart';
import 'monochrome_theme.dart';
import 'monolith_theme.dart';
import 'mornye_theme.dart';
import 'reference_theme.dart';
import 'retro_analog_theme.dart';
import 'soft_3d_theme.dart';
import 'soft_touch_theme.dart';

/// App-wide UI layout & visual theme preset.
enum AppUiStyle {
  beatboss('beatboss', 12),
  aurora('aurora', 16),
  mornye('mornye', MornyeTheme.radiusCover),
  monolith('monolith', 0),
  liquid('liquid', 16),
  nightGlow('nightGlow', 22),
  outlinePop('outlinePop', 14),
  // Appended only. Every value above keeps its original storage id because
  // those ids are written into v1 backups and per-style profile keys.
  retroAnalog('retroAnalog', RetroAnalogTheme.defaultCoverRadius),
  cyberpunk('cyberpunk', CyberpunkTheme.defaultCoverRadius),
  amoledBlack('amoledBlack', AmoledTheme.radius),
  monochrome('monochrome', MonochromeTheme.radius),
  softTouch('softTouch', SoftTouchTheme.radius),
  soft3d('soft3d', Soft3DTheme.radius);

  const AppUiStyle(this.storageId, this.defaultCoverRadius);

  // These identifiers are part of the v1 backup format.
  final String storageId;
  final double defaultCoverRadius;

  Color get defaultAccent => switch (this) {
        AppUiStyle.monolith => MonolithTheme.defaultAccent,
        AppUiStyle.retroAnalog => RetroAnalogTheme.defaultAccent,
        AppUiStyle.cyberpunk => CyberpunkTheme.defaultAccent,
        AppUiStyle.amoledBlack => AmoledTheme.defaultAccent,
        AppUiStyle.monochrome => MonochromeTheme.defaultAccent,
        AppUiStyle.softTouch => SoftTouchTheme.light.control,
        AppUiStyle.soft3d => Soft3DTheme.light.control,
        _ => const Color(0xFF1DB954),
      };
}

extension ReferenceUiStyle on AppUiStyle {
  bool get hasReferenceLyrics =>
      this == AppUiStyle.nightGlow || this == AppUiStyle.outlinePop;
}

AppUiStyle uiStyleFromString(String? raw) {
  return AppUiStyle.values.firstWhere(
    (s) => s.storageId == raw,
    orElse: () => AppUiStyle.beatboss,
  );
}

/// Shared between profile decoding, the editor and its reset action.
abstract final class LyricsDefaults {
  static const size = 20.0;
  static const minSize = 14.0;
  static const maxSize = 30.0;
  static const dim = 0.22;
  static const highContrastDim = 0.82;
  static const minDim = 0.10;
  static const maxDim = 0.55;
  static const karaoke = true;

  static double minimumDim({required bool reference, required bool karaoke}) {
    if (reference) return .47;
    return karaoke ? .38 : minDim;
  }

  static bool centered(AppUiStyle style) => !style.hasReferenceLyrics;
}

class AppTheme {
  // BeatBoss Color Palette
  static const PageTransitionsTheme _fluidPageTransitions =
      PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: _FluidFadeSlideTransitionsBuilder(),
      TargetPlatform.linux: _FluidFadeSlideTransitionsBuilder(),
    },
  );

  static ThemeData _withFluidTransitions(ThemeData theme) =>
      theme.copyWith(pageTransitionsTheme: _fluidPageTransitions);
  static Color accentColor = const Color(0xFF1DB954);
  static Color get primaryGreen => accentColor;

  /// Retain the chosen hue while keeping small accent labels readable.
  static Color labelAccent(Color accent, Color surface) {
    final bg = surface.computeLuminance();
    final target = bg > .179 ? Colors.black : Colors.white;
    for (var step = 0; step <= 10; step++) {
      final candidate = Color.lerp(accent, target, step / 10)!;
      final fg = Color.alphaBlend(candidate, surface).computeLuminance();
      final ratio = fg > bg ? (fg + .05) / (bg + .05) : (bg + .05) / (fg + .05);
      if (ratio >= 4.5) return candidate;
    }
    return target;
  }
  static AppUiStyle uiStyle = AppUiStyle.beatboss;

  /// Resolve the preview surface and its action colors from the candidate
  /// theme. Never borrow the active player's artwork or global accent.
  static ({Color surface, Color halo, Color ink, Color detail,
      Color action, Color onAction}) previewPalette(
    AppUiStyle style, ColorScheme scheme, {required bool highContrast}
  ) {
    final dark = scheme.brightness == Brightness.dark;
    final surface = shellBackground(dark, style, scheme.primary)
        .withValues(alpha: 1);
    final ink = surface.computeLuminance() > .179 ? Colors.black : Colors.white;
    final tint = switch (style) {
      AppUiStyle.nightGlow => ReferenceTheme.mint,
      AppUiStyle.outlinePop => ReferenceTheme.lavender,
      AppUiStyle.retroAnalog => RetroAnalogTheme.panelTint(dark),
      AppUiStyle.cyberpunk => CyberpunkTheme.panelTint(dark),
      AppUiStyle.amoledBlack => AmoledTheme.defaultAccent,
      AppUiStyle.monochrome => MonochromeTheme.defaultAccent,
      AppUiStyle.softTouch => SoftTouchTheme.light.control,
      AppUiStyle.soft3d => Soft3DTheme.light.control,
      _ => scheme.primary,
    };
    final strength = switch (style) {
      AppUiStyle.monolith => 0.0,
      AppUiStyle.aurora || AppUiStyle.liquid => .19,
      AppUiStyle.nightGlow || AppUiStyle.outlinePop => .15,
      AppUiStyle.retroAnalog => RetroAnalogTheme.panelTintStrength,
      AppUiStyle.cyberpunk => CyberpunkTheme.panelTintStrength,
      AppUiStyle.amoledBlack => .05,
      AppUiStyle.monochrome => .07,
      AppUiStyle.softTouch => .12,
      AppUiStyle.soft3d => .14,
      _ => .08,
    };
    final halo = highContrast ? surface : Color.lerp(surface, tint, strength)!;
    final action = highContrast ? ink : labelAccent(tint, surface);
    return (
      surface: surface,
      halo: halo,
      ink: ink,
      detail: highContrast ? ink : labelAccent(Color.lerp(surface, ink, .72)!, halo),
      action: action,
      onAction: labelAccent(surface, action),
    );
  }

  static Color shellBackground(bool isDark,
      [AppUiStyle? style, Color? accent]) {
    switch (style ?? uiStyle) {
      case AppUiStyle.nightGlow:
        return isDark ? ReferenceTheme.night : const Color(0xFFF1F7F2);
      case AppUiStyle.outlinePop:
        return isDark ? const Color(0xFF211D2C) : const Color(0xFFFFF7E7);
      case AppUiStyle.beatboss:
        return isDark ? darkBackground : lightBackground;
      case AppUiStyle.aurora:
        return AuroraTheme.scaffoldBackground(isDark, accent ?? accentColor);
      case AppUiStyle.mornye:
        return MornyeTheme.scaffoldBackground(isDark);
      case AppUiStyle.monolith:
        return MonolithTheme.scaffoldBackground(isDark);
      case AppUiStyle.liquid:
        return LiquidGlassTheme.scaffoldBackground(isDark);
      case AppUiStyle.retroAnalog:
        return RetroAnalogTheme.scaffoldBackground(isDark);
      case AppUiStyle.cyberpunk:
        return CyberpunkTheme.scaffoldBackground(isDark);
      case AppUiStyle.amoledBlack:
        return AmoledTheme.scaffoldBackground(isDark);
      case AppUiStyle.monochrome:
        return MonochromeTheme.scaffoldBackground(isDark);
      case AppUiStyle.softTouch:
        return SoftTouchTheme.scaffoldBackground(isDark);
      case AppUiStyle.soft3d:
        return Soft3DTheme.scaffoldBackground(isDark);
    }
  }

  static Color sidebarBackground(bool isDark, [AppUiStyle? style]) {
    switch (style ?? uiStyle) {
      case AppUiStyle.nightGlow:
        return isDark ? const Color(0xFF19241D) : const Color(0xFFE2EEE5);
      case AppUiStyle.outlinePop:
        return isDark ? const Color(0xFF332D45) : const Color(0xFFE7DDFD);
      case AppUiStyle.beatboss:
        return isDark ? darkSidebar : lightSidebar;
      case AppUiStyle.aurora:
        return AuroraTheme.sidebarBackground(isDark, accentColor);
      case AppUiStyle.mornye:
        return MornyeTheme.sidebarBackground(isDark);
      case AppUiStyle.monolith:
        return MonolithTheme.sidebarBackground(isDark);
      case AppUiStyle.liquid:
        return LiquidGlassTheme.sidebarBackground(isDark);
      case AppUiStyle.retroAnalog:
        return RetroAnalogTheme.sidebarBackground(isDark);
      case AppUiStyle.cyberpunk:
        return CyberpunkTheme.sidebarBackground(isDark);
      case AppUiStyle.amoledBlack:
        return AmoledTheme.sidebarBackground(isDark);
      case AppUiStyle.monochrome:
        return MonochromeTheme.sidebarBackground(isDark);
      case AppUiStyle.softTouch:
        return SoftTouchTheme.sidebarBackground(isDark);
      case AppUiStyle.soft3d:
        return Soft3DTheme.sidebarBackground(isDark);
    }
  }

  static Color cardBackground(bool isDark,
      [AppUiStyle? style, Color? accent]) {
    switch (style ?? uiStyle) {
      case AppUiStyle.nightGlow:
        return isDark ? ReferenceTheme.nightPanel : const Color(0xFFE5F0E7);
      case AppUiStyle.outlinePop:
        return isDark ? const Color(0xFF39324B) : const Color(0xFFFFFCF6);
      case AppUiStyle.beatboss:
        return isDark ? darkCard : lightCard;
      case AppUiStyle.aurora:
        return AuroraTheme.cardBackground(isDark, accent ?? accentColor);
      case AppUiStyle.mornye:
        return MornyeTheme.cardBackground(isDark);
      case AppUiStyle.monolith:
        return MonolithTheme.cardBackground(isDark);
      case AppUiStyle.liquid:
        return LiquidGlassTheme.cardBackground(isDark);
      case AppUiStyle.retroAnalog:
        return RetroAnalogTheme.cardBackground(isDark);
      case AppUiStyle.cyberpunk:
        return CyberpunkTheme.cardBackground(isDark);
      case AppUiStyle.amoledBlack:
        return AmoledTheme.cardBackground(isDark);
      case AppUiStyle.monochrome:
        return MonochromeTheme.cardBackground(isDark);
      case AppUiStyle.softTouch:
        return SoftTouchTheme.cardBackground(isDark);
      case AppUiStyle.soft3d:
        return Soft3DTheme.cardBackground(isDark);
    }
  }

  static const List<({String name, Color color})> accentPresets = [
    (name: 'Spotify Green', color: Color(0xFF1DB954)),
    (name: 'Electric Blue', color: Color(0xFF3B82F6)),
    (name: 'Violet', color: Color(0xFF8B5CF6)),
    (name: 'Crimson Rose', color: Color(0xFFF43F5E)),
    (name: 'Amber Gold', color: Color(0xFFF59E0B)),
    (name: 'Ocean Teal', color: Color(0xFF14B8A6)),
    (name: 'Coral Orange', color: Color(0xFFFF6B35)),
    (name: 'Indigo', color: Color(0xFF5C6BC0)),
    (name: 'Hot Pink', color: Color(0xFFEC4899)),
    (name: 'Cyan', color: Color(0xFF06B6D4)),
    (name: 'Lime', color: Color(0xFF84CC16)),
    (name: 'Silver', color: Color(0xFFE5E7EB)),
    (name: 'Monolith Red', color: Color(0xFFE52A20)),
  ];

  static const Color darkBackground = Color(0xFF020202);
  static const Color darkSidebar = Color(0xFF0A0A0A);
  static const Color darkCard = Color(0xFF1A1A1A);
  static const Color lightBackground = Color(0xFFF0F0F3); // Darker off-white
  static const Color lightSidebar = Color(0xFFE8E8EB);
  static const Color lightCard =
      Color(0xFFFFFFFF); // Keep cards white for contrast, background is darker

  // Respect the native shapes supplied by the four dedicated theme builders.
  // For any surface they leave unset, use the same palette as their cards.
  static ThemeData _surfaceTheme(ThemeData base, AppUiStyle style) {
    final dark = base.brightness == Brightness.dark;
    final colors = base.colorScheme;
    final panel = cardBackground(dark, style, colors.primary);
    final pop = style == AppUiStyle.outlinePop;
    final glow = style == AppUiStyle.nightGlow;
    final radius = switch (style) {
      AppUiStyle.monolith => 0.0,
      AppUiStyle.beatboss => 12.0,
      AppUiStyle.outlinePop => 16.0,
      AppUiStyle.aurora => 20.0,
      AppUiStyle.mornye => 18.0,
      AppUiStyle.liquid => 22.0,
      AppUiStyle.nightGlow => 24.0,
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => AmoledTheme.radius,
      AppUiStyle.monochrome => MonochromeTheme.radius,
      AppUiStyle.softTouch => SoftTouchTheme.radius,
      AppUiStyle.soft3d => Soft3DTheme.radius,
    };
    final edge = pop
        ? BorderSide(
            color: dark ? ReferenceTheme.lavender : ReferenceTheme.ink,
            width: 2,
          )
        : glow
            ? BorderSide(color: colors.onSurface.withValues(alpha: .14))
            : BorderSide.none;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: edge,
    );
    final sheet = base.bottomSheetTheme;
    final menu = base.popupMenuTheme;
    final dialog = base.dialogTheme;
    final ink = colors.primary.computeLuminance() > .179
        ? Colors.black
        : Colors.white;
    ButtonStyle? readable(ButtonStyle? style) {
      if (style?.backgroundColor?.resolve({}) != colors.primary) return style;
      return style?.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) =>
            states.contains(WidgetState.disabled)
                ? style.foregroundColor?.resolve(states)
                : ink),
      );
    }

    final snack = base.snackBarTheme;
    return base.copyWith(
      colorScheme: colors.copyWith(
        onPrimary: ink,
        surfaceContainerHighest: pop || glow ? panel : null,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: readable(base.elevatedButtonTheme.style),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: readable(base.filledButtonTheme.style),
      ),
      cardTheme: pop || glow
          ? base.cardTheme.copyWith(shape: shape, color: panel)
          : base.cardTheme,
      bottomSheetTheme: sheet.copyWith(
        backgroundColor: sheet.backgroundColor ?? panel,
        modalBackgroundColor: sheet.modalBackgroundColor ?? sheet.backgroundColor ?? panel,
        surfaceTintColor: sheet.surfaceTintColor ?? Colors.transparent,
        shape: sheet.shape ?? RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
          side: edge,
        ),
      ),
      popupMenuTheme: menu.copyWith(
        color: menu.color ?? panel,
        shape: menu.shape ?? shape,
        surfaceTintColor: menu.surfaceTintColor ?? Colors.transparent,
      ),
      dialogTheme: dialog.copyWith(
        backgroundColor: pop || glow ? panel : dialog.backgroundColor ?? panel,
        shape: pop || glow ? shape : dialog.shape ?? shape,
        surfaceTintColor: dialog.surfaceTintColor ?? Colors.transparent,
      ),
      snackBarTheme: snack.backgroundColor == colors.primary
          ? snack.copyWith(
              contentTextStyle: (snack.contentTextStyle ?? const TextStyle())
                  .copyWith(color: ink),
            )
          : snack,
    );
  }

  static ThemeData get darkTheme => buildDarkTheme();

  static ThemeData buildDarkTheme({
    String? fontFamily,
    AppUiStyle uiStyle = AppUiStyle.beatboss,
    Color? accent,
  }) =>
      _surfaceTheme(
        _buildDarkTheme(
          fontFamily: fontFamily,
          uiStyle: uiStyle,
          accent: accent,
        ),
        uiStyle,
      );

  static ThemeData _buildDarkTheme({
    String? fontFamily,
    AppUiStyle uiStyle = AppUiStyle.beatboss,
    Color? accent,
  }) {
    final resolvedAccent = accent ?? primaryGreen;
    if (uiStyle == AppUiStyle.aurora) {
      return _withFluidTransitions(AuroraTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.mornye) {
      return _withFluidTransitions(MornyeTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.monolith) {
      return _withFluidTransitions(MonolithTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.liquid) {
      return _withFluidTransitions(LiquidGlassTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.retroAnalog) {
      return _withFluidTransitions(RetroAnalogTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      return _withFluidTransitions(CyberpunkTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.amoledBlack) {
      return _withFluidTransitions(AmoledTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.monochrome) {
      return _withFluidTransitions(MonochromeTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.softTouch) {
      return _withFluidTransitions(SoftTouchTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.soft3d) {
      return _withFluidTransitions(Soft3DTheme.buildTheme(
        isDark: true,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    final family = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;
    final scaffoldBg = shellBackground(true, uiStyle, resolvedAccent);
    final cardBg = cardBackground(true, uiStyle, resolvedAccent);
    final cardShapeRadius = uiStyle == AppUiStyle.aurora ? 16.0 : 12.0;
    final dialogRadius = uiStyle == AppUiStyle.beatboss ? 15.0 : 24.0;
    final colorScheme = uiStyle == AppUiStyle.aurora
        ? ColorScheme.fromSeed(
            seedColor: resolvedAccent,
            brightness: Brightness.dark,
            dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          )
        : ColorScheme.dark(
            primary: resolvedAccent,
            secondary: resolvedAccent,
            surface: cardBg,
          );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: family,
      primaryColor: resolvedAccent,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: resolvedAccent),
        actionsIconTheme: IconThemeData(color: resolvedAccent),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: scaffoldBg,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarDividerColor: Colors.transparent,
        ),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          fontFamily: family,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardShapeRadius)),
      ),
      iconTheme: const IconThemeData(color: Colors.white70),
      textTheme: const TextTheme(
        headlineLarge:
            TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        headlineMedium:
            TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: Colors.white),
        bodyLarge: TextStyle(color: Colors.white),
        bodyMedium: TextStyle(color: Colors.white70),
        bodySmall: TextStyle(color: Colors.white30),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: resolvedAccent,
        inactiveTrackColor: Colors.white12,
        thumbColor: resolvedAccent,
        overlayColor: resolvedAccent.withValues(alpha: 0.16),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: uiStyle == AppUiStyle.aurora ? 7.0 : 5.5,
          pressedElevation: 2,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackHeight: uiStyle == AppUiStyle.aurora ? 5.0 : 2.5,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: resolvedAccent,
          foregroundColor: Colors.black,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: resolvedAccent),
        ),
        hintStyle: const TextStyle(color: Colors.white30),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg.withValues(alpha: 0.96),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(dialogRadius)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: resolvedAccent,
        contentTextStyle: TextStyle(color: Colors.black, fontFamily: family),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      pageTransitionsTheme: _fluidPageTransitions,
    );
  }

  static ThemeData get lightTheme => buildLightTheme();

  static ThemeData buildLightTheme({
    String? fontFamily,
    AppUiStyle uiStyle = AppUiStyle.beatboss,
    Color? accent,
  }) =>
      _surfaceTheme(
        _buildLightTheme(
          fontFamily: fontFamily,
          uiStyle: uiStyle,
          accent: accent,
        ),
        uiStyle,
      );

  static ThemeData _buildLightTheme({
    String? fontFamily,
    AppUiStyle uiStyle = AppUiStyle.beatboss,
    Color? accent,
  }) {
    final resolvedAccent = accent ?? primaryGreen;
    if (uiStyle == AppUiStyle.aurora) {
      return _withFluidTransitions(AuroraTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.mornye) {
      return _withFluidTransitions(MornyeTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.monolith) {
      return _withFluidTransitions(MonolithTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.liquid) {
      return _withFluidTransitions(LiquidGlassTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.retroAnalog) {
      return _withFluidTransitions(RetroAnalogTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      return _withFluidTransitions(CyberpunkTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.amoledBlack) {
      return _withFluidTransitions(AmoledTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.monochrome) {
      return _withFluidTransitions(MonochromeTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.softTouch) {
      return _withFluidTransitions(SoftTouchTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.soft3d) {
      return _withFluidTransitions(Soft3DTheme.buildTheme(
        isDark: false,
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    final family = (fontFamily != null && fontFamily.trim().isNotEmpty)
        ? fontFamily.trim()
        : null;
    final scaffoldBg = shellBackground(false, uiStyle, resolvedAccent);
    final cardBg = cardBackground(false, uiStyle, resolvedAccent);
    final cardShapeRadius = uiStyle == AppUiStyle.aurora ? 16.0 : 12.0;
    final dialogRadius = uiStyle == AppUiStyle.beatboss ? 15.0 : 24.0;
    final colorScheme = uiStyle == AppUiStyle.aurora
        ? ColorScheme.fromSeed(
            seedColor: resolvedAccent,
            brightness: Brightness.light,
            dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          )
        : ColorScheme.light(
            primary: resolvedAccent,
            secondary: resolvedAccent,
            surface: cardBg,
          );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: family,
      primaryColor: resolvedAccent,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.black,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          fontFamily: family,
        ),
        iconTheme: IconThemeData(color: resolvedAccent),
        actionsIconTheme: IconThemeData(color: resolvedAccent),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: scaffoldBg,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardShapeRadius)),
      ),
      iconTheme: const IconThemeData(color: Colors.black54),
      textTheme: const TextTheme(
        headlineLarge:
            TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        headlineMedium:
            TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: Colors.black, fontSize: 17),
        bodyLarge: TextStyle(color: Colors.black, fontSize: 17),
        bodyMedium: TextStyle(
            color: Colors.black87, fontSize: 15), // Darker for readability
        bodySmall: TextStyle(color: Colors.black54), // Darker for readability
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: resolvedAccent,
        inactiveTrackColor: Colors.black12,
        thumbColor: resolvedAccent,
        overlayColor: resolvedAccent.withValues(alpha: 0.16),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: uiStyle == AppUiStyle.aurora ? 7.0 : 5.5,
          pressedElevation: 2,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackHeight: uiStyle == AppUiStyle.aurora ? 5.0 : 2.5,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: resolvedAccent,
          foregroundColor: Colors.black,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSidebar,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: resolvedAccent),
        ),
        hintStyle: const TextStyle(color: Colors.black38),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg.withValues(alpha: 0.96),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(dialogRadius)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: resolvedAccent,
        contentTextStyle: TextStyle(color: Colors.black, fontFamily: family),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      pageTransitionsTheme: _fluidPageTransitions,
    );
  }
}

class _FluidFadeSlideTransitionsBuilder extends PageTransitionsBuilder {
  const _FluidFadeSlideTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.035, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
