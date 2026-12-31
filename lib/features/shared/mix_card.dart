import 'shelf_presentation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import 'cover_frame.dart';
import 'media_card.dart';

/// A "made for you" card: a 2x2 collage of covers, the title over the art and
/// a round play button.
class MixCard extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Cover URLs to collage (the first four are used). Missing ones get a
  /// gradient placeholder.
  final List<String?> covers;

  /// Optional ready-to-render playlist artwork instead of a collage.
  final Widget? artwork;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;

  const MixCard({
    super.key,
    required this.title,
    this.subtitle,
    this.covers = const [],
    this.artwork,
    this.onTap,
    this.onPlay,
  });

  static const double width = 170;

  String? _cover(int i) => i < covers.length ? covers[i] : null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final preference =
        context.select<SettingsService, double>((s) => s.cardRadius);
    final cardRadius = CoverFrame.radius(uiStyle, preference);
    if (ShelfPresentation.of(context)?.mode == ShelfMode.list) {
      return Material(type: MaterialType.transparency,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onTap,
          leading: SizedBox.square(dimension: 52, child: CoverFrame(
            style: uiStyle, preference: preference,
            child: artwork ?? CoverArt(imageUrl: _cover(0), seed: title, iconSize: 22),
          )),
          title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: subtitle == null ? null
              : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: onPlay == null ? null : IconButton(
            tooltip: Localizations.localeOf(context).languageCode == 'ar' ? 'تشغيل $title' : 'Play $title',
            onPressed: onPlay, icon: const Icon(Icons.play_arrow_rounded)),
        ),
      );
    }
    final isMonolith = uiStyle == AppUiStyle.monolith;
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cardRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: CoverFrame(
                style: uiStyle,
                preference: preference,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (artwork != null) ...[
                      CoverArt(imageUrl: null, seed: title, iconSize: 32),
                      artwork!,
                    ] else Column(
                      children: [
                        for (var row = 0; row < 2; row++)
                          Expanded(
                            child: Row(
                              children: [
                                for (var col = 0; col < 2; col++)
                                  Expanded(
                                    child: CoverArt(
                                      imageUrl: _cover(row * 2 + col),
                                      seed: '$title${row * 2 + col}',
                                      cacheWidth: 200,
                                      iconSize: 24,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC000000)],
                          stops: [0.4, 1],
                        ),
                      ),
                    ),
                    Positioned.directional(
                      textDirection: Directionality.of(context),
                      start: 10,
                      end: onPlay == null ? 10 : 58,
                      bottom: 10,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (onPlay != null)
                      Positioned.directional(
                        textDirection: Directionality.of(context),
                        end: 8,
                        bottom: 8,
                        child: Material(
                          color: scheme.primary,
                          shape: isMonolith
                              ? const RoundedRectangleBorder()
                              : const CircleBorder(),
                          elevation: 3,
                          child: InkWell(
                            customBorder: isMonolith
                                ? const RoundedRectangleBorder()
                                : const CircleBorder(),
                            onTap: onPlay,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.play_arrow_rounded,
                                  size: 24,
                                  color: scheme.onPrimary,
                                  semanticLabel: 'Play $title'),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
