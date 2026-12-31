import 'shelf_presentation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/amoled_theme.dart';
import '../../core/theme/cyberpunk_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/monochrome_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/retro_analog_theme.dart';
import '../../core/theme/reference_theme.dart';
import 'media_card.dart';

/// Number of quick-pick columns for a given screen width.
int quickPickColumns(double width) {
  if (width < 768) return 2;
  if (width < 1200) return 3;
  return 4;
}

/// A compact row: small art and a title, filled with the surface colour.
class QuickPickTile extends StatelessWidget {
  final String title;
  final String? imageUrl;
  final bool playing;
  final AppUiStyle? previewStyle;
  final VoidCallback? onTap;

  const QuickPickTile({
    super.key,
    required this.title,
    this.imageUrl,
    this.playing = false,
    this.previewStyle,
    this.onTap,
  });

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uiStyle = previewStyle ??
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (uiStyle == AppUiStyle.nightGlow || uiStyle == AppUiStyle.outlinePop) {
      final pop = uiStyle == AppUiStyle.outlinePop;
      final highContrast = MediaQuery.highContrastOf(context);
      final accent = scheme.primary;
      final panel = isDark ? ReferenceTheme.nightPanel : const Color(0xFFE4F0E7);
      final fill = pop
          ? (playing ? ReferenceTheme.lime : ReferenceTheme.ice)
          : panel;
      final ink = pop || !isDark ? ReferenceTheme.ink : Colors.white;
      final radius = BorderRadius.circular(pop ? 14 : 32);
      final cover = CoverArt(
        imageUrl: imageUrl,
        seed: title,
        cacheWidth: 150,
        iconSize: 22,
      );
      return Semantics(
        button: true,
        selected: playing,
        child: DecoratedBox(
          decoration: pop
              ? ReferenceTheme.outline(color: fill, radius: 14, depth: 3)
              : BoxDecoration(
                  color: fill,
                  borderRadius: radius,
                  border: Border.all(
                    color: highContrast
                        ? ink
                        : playing ? accent : ink.withValues(alpha: .12),
                    width: playing ? 2 : 1,
                  ),
                  boxShadow: playing && !highContrast
                      ? [BoxShadow(color: accent.withValues(alpha: .28), blurRadius: 12)]
                      : null,
                ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(7, 7, 12, 7),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 42,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(pop ? 8 : 21),
                        child: cover,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontFamilyFallback: const ['PlexArabic'],
                          fontSize: 13,
                          fontWeight: pop ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (playing)
                      Icon(Icons.graphic_eq_rounded, size: 18, color: ink),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final radius = switch (uiStyle) {
      AppUiStyle.aurora || AppUiStyle.liquid => 14.0,
      AppUiStyle.mornye => 10.0,
      AppUiStyle.monolith => 0.0,
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => AmoledTheme.radiusSmall,
      AppUiStyle.monochrome => MonochromeTheme.radiusSmall,
      AppUiStyle.softTouch => 18.0,
      AppUiStyle.soft3d => 14.0,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss =>
        8.0,
    };

    final rowContent = SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(
            width: height,
            height: height,
            child: CoverArt(
                imageUrl: imageUrl,
                seed: title,
                cacheWidth: 150,
                iconSize: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamilyFallback: const ['PlexArabic'],
                color: playing
                    ? AppTheme.labelAccent(scheme.primary, scheme.surfaceContainerHighest)
                    : scheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );

    if (uiStyle == AppUiStyle.liquid) {
      return LiquidGlassTheme.glassSurface(
        radius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: rowContent,
          ),
        ),
      );
    }

    return Material(
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: switch (uiStyle) {
          AppUiStyle.mornye => BorderSide(
              color: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.08),
              width: 0.5,
            ),
          AppUiStyle.monolith => BorderSide(
              color: MonolithTheme.border(isDark),
              width: 1,
            ),
          AppUiStyle.retroAnalog =>
            BorderSide(color: RetroAnalogTheme.rule(isDark), width: 1),
          AppUiStyle.cyberpunk =>
            BorderSide(color: CyberpunkTheme.grid(isDark), width: 1),
          AppUiStyle.nightGlow ||
          AppUiStyle.outlinePop ||
          AppUiStyle.beatboss ||
          AppUiStyle.aurora ||
          AppUiStyle.liquid ||
          AppUiStyle.amoledBlack ||
          AppUiStyle.monochrome ||
          AppUiStyle.softTouch ||
          AppUiStyle.soft3d =>
            BorderSide.none,
        },
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: rowContent,
      ),
    );
  }
}

/// [tiles] in a grid of [quickPickColumns] columns, each [QuickPickTile.height]
/// tall.
class QuickPickGrid extends StatelessWidget {
  final List<Widget> tiles;
  const QuickPickGrid({super.key, required this.tiles});

  static const double spacing = 10;

  @override
  Widget build(BuildContext context) {
    final scope = ShelfPresentation.of(context);
    Widget render(int count) => LayoutBuilder(builder: (context, constraints) {
      final columns = scope?.mode == ShelfMode.list || constraints.maxWidth < 320 ||
              MediaQuery.textScalerOf(context).scale(13) > 19
          ? 1
          : quickPickColumns(constraints.maxWidth);
      final tileWidth =
          (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final tile in tiles.take(count)) SizedBox(width: tileWidth, child: tile),
        ],
      );
    });
    final limit = scope?.limit ?? 0;
    if (limit == 0) return render(tiles.length);
    return ShelfWindow(total: tiles.length, limit: limit, builder: render);
  }
}
