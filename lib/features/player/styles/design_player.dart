import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/models/player_controls.dart';
import '../../../core/models/player_design.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/media_card.dart';
import '../artwork_theme.dart';
import '../player_seekbar.dart';
import '../../lyrics/lyrics_screen.dart';
import '../../queue/queue_screen.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/transport_row.dart';

const _designNames = [
  'Classic Square',
  'Current',
  'Reflect',
  'Vinyl',
  'Minimal',
  'Cassette',
  'Visualizer',
  'Lyrics Focus',
];

/// True when this theme should show the shared design player instead of its own.
///
/// The stored player design is written into every theme profile as a starting
/// value, so its presence proves nothing. Only an explicit pick by the user
/// counts, and the glass theme keeps its own design player either way.
bool designPlayerRequested(BuildContext context) {
  final settings = context.read<SettingsService>();
  return designPlayerApplies(settings.uiStyle, settings.playerDesignChosen);
}

/// The rule on its own: the glass theme keeps its own player, and every other
/// theme only leaves its own player once the user has picked a layout.
bool designPlayerApplies(AppUiStyle style, bool chosen) =>
    style != AppUiStyle.liquid && chosen;

/// Opens the shared portrait player for the design the user picked in this
/// theme's profile. One live playback model behind every layout.
void showDesignExpandedPlayer(BuildContext context) {
  final viewPadding = MediaQuery.viewPaddingOf(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetContext).pop(),
      child: DesignNowPlaying(
        topInset: viewPadding.top,
        bottomInset: viewPadding.bottom,
      ),
    ),
  );
}

/// The shared portrait player on its own, so it can also be rendered
/// outside the sheet it normally opens in.
class DesignNowPlaying extends StatelessWidget {
  const DesignNowPlaying(
      {super.key, required this.topInset, required this.bottomInset});

  final double topInset;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final player = context.read<AudioPlayerService>();
    final design = settings.playerDesign;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final snap = context.select<
        AudioPlayerService,
        ({
          Track? track,
          bool playing,
          bool buffering,
          int position,
          int duration,
          bool shuffle,
        })>(
      (p) => (
        track: p.currentTrack,
        playing: p.isPlaying,
        buffering: p.isBuffering,
        position: p.position.inMilliseconds,
        duration: p.duration.inMilliseconds,
        shuffle: p.shuffleEnabled,
      ),
    );
    final track = snap.track;
    if (track == null) return const SizedBox.shrink();
    final isFav = context.select<LocalLibraryService, bool>(
        (lib) => lib.isFavourite(track.id));

    final art = track.displayImage;
    final seed = track.title;
    final ratio = snap.duration <= 0
        ? 0.0
        : (snap.position / snap.duration).clamp(0.0, 1.0);

    Widget artwork(double side, {double radius = 18, bool circle = false}) {
      final box = SizedBox(
        width: side,
        height: side,
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(circle ? side / 2 : radius),
          child: CoverArt(imageUrl: art, seed: seed, iconSize: side * .3),
        ),
      );
      return circle
          ? Stack(alignment: Alignment.center, children: [
              box,
              // The record label covers the artwork's centre so the disc reads
              // as a record, with a small hole in the middle of it.
              Container(
                width: side * .34,
                height: side * .34,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: scheme.onSurface.withValues(alpha: .12)),
                ),
                child: Center(
                  child: Container(
                    width: side * .05,
                    height: side * .05,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: .25),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ])
          : box;
    }

    Widget body() {
      final width = MediaQuery.sizeOf(context).width;
      final side = width - 56;
      switch (design) {
        case PlayerDesign.vinyl:
          return artwork(side * .92, circle: true);
        case PlayerDesign.minimal:
          return artwork(side * .46, radius: 10);
        case PlayerDesign.cassette:
          return Container(
            width: side,
            height: side * .62,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: scheme.onSurface.withValues(alpha: .12)),
            ),
            child: Stack(alignment: Alignment.center, children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _reel(scheme, side * .16),
                  _reel(scheme, side * .16),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SizedBox(
                    width: side * .5,
                    height: 22,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: CoverArt(
                          imageUrl: art, seed: seed, iconSize: 14),
                    ),
                  ),
                ),
              ),
            ]),
          );
        case PlayerDesign.reflect:
          return Column(mainAxisSize: MainAxisSize.min, children: [
            artwork(side, radius: 8),
            const SizedBox(height: 6),
            Opacity(
              opacity: .22,
              child: Transform.flip(
                flipY: true,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: .22,
                    child: artwork(side, radius: 8),
                  ),
                ),
              ),
            ),
          ]);
        case PlayerDesign.visualizer:
          return Stack(alignment: Alignment.bottomCenter, children: [
            artwork(side),
            Container(
              height: side * .3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.surface.withValues(alpha: 0),
                    scheme.surface.withValues(alpha: .72),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 22; i++)
                    Container(
                      width: 4,
                      height: 10 +
                          (i * 7 % 34).toDouble() * (snap.playing ? 1 : .4),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
          ]);
        case PlayerDesign.lyricsFocus:
          return Column(mainAxisSize: MainAxisSize.min, children: [
            artwork(side * .58, radius: 14),
            const SizedBox(height: 22),
            Text(track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(track.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface.withValues(alpha: .6))),
          ]);
        case PlayerDesign.classicSquare:
        case PlayerDesign.current:
          return artwork(side, radius: design == PlayerDesign.current ? 0 : 16);
      }
    }

    final showHeadline = design != PlayerDesign.lyricsFocus;
    // The same artwork tint the theme players use, so the shared player does
    // not look foreign on a theme that colours its player from the cover.
    return ArtworkTheme.withPalette(
      imageUrl: art,
      enabled: settings.useDynamicPlayerColors,
      builder: (context, artScheme, artworkScheme) => Scaffold(
      backgroundColor: Color.alphaBlend(
        (artworkScheme ?? artScheme)
            .primary
            .withValues(alpha: isDark ? .10 : .06),
        theme.scaffoldBackgroundColor,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              20, (topInset > 0 ? topInset : 16) + 18, 20, bottomInset + 16),
          child: Column(children: [
            Row(children: [
              IconButton(
                tooltip: ar ? 'إغلاق' : 'Close',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.keyboard_arrow_down_rounded,
                    color: scheme.onSurface),
              ),
              const Spacer(),
              Text(
                _designNames[design.index],
                style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurface.withValues(alpha: .55)),
              ),
              const Spacer(),
              IconButton(
                tooltip: isFav
                    ? (ar ? 'إزالة من المفضلة' : 'Remove from favourites')
                    : (ar ? 'إضافة إلى المفضلة' : 'Add to favourites'),
                onPressed: () => context
                    .read<LocalLibraryService>()
                    .toggleFavourite(track),
                icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? scheme.primary : scheme.onSurface),
              ),
            ]),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: KeyedSubtree(
                    key: ValueKey('design-player-body-${design.id}'),
                    child: body(),
                  ),
                ),
              ),
            ),
            if (showHeadline) ...[
              Text(track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface.withValues(alpha: .6))),
              const SizedBox(height: 14),
            ],
            PlayerSeekBar(
              style: settings.seekbarStyle,
              value: (ratio * 1000).round(),
              bufferedValue: (ratio * 1000).round(),
              seed: track.id,
              isDark: isDark,
              isPlaying: snap.playing,
              accentColor: scheme.primary,
              onChanged: (value) => player.seekToSlider(value),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_clock(snap.position),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: .6))),
                  Text(_clock(snap.duration),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: .6))),
                ],
              ),
            ),
            const SizedBox(height: 6),
            TransportRow(order: settings.transportOrder, children: [
              IconButton(
                tooltip: ar ? 'عشوائي' : 'Shuffle',
                onPressed: () => player.toggleShuffle(),
                icon: Icon(Icons.shuffle_rounded,
                    color: snap.shuffle
                        ? scheme.primary
                        : scheme.onSurface.withValues(alpha: .7)),
              ),
              IconButton(
                tooltip: ar ? 'السابق' : 'Previous',
                onPressed: () => player.previousTrack(),
                icon: Icon(Icons.skip_previous_rounded,
                    size: 32, color: scheme.onSurface),
              ),
              FilledButton(
                onPressed: () => player.togglePlayPause(),
                style: FilledButton.styleFrom(
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(16),
                  backgroundColor: scheme.primary,
                  foregroundColor: AppTheme.labelAccent(
                      scheme.surface, scheme.primary),
                ),
                child: Icon(
                    snap.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 30),
              ),
              IconButton(
                tooltip: ar ? 'التالي' : 'Next',
                onPressed: () => player.nextTrack(),
                icon: Icon(Icons.skip_next_rounded,
                    size: 32, color: scheme.onSurface),
              ),
              IconButton(
                tooltip: ar ? 'الكلمات' : 'Lyrics',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const LyricsScreen()),
                ),
                icon: Icon(Icons.lyrics_rounded,
                    color: scheme.onSurface.withValues(alpha: .7)),
              ),
              IconButton(
                tooltip: ar ? 'الطابور' : 'Queue',
                onPressed: () => QueueScreen.open(context),
                icon: Icon(Icons.queue_music_rounded,
                    color: scheme.onSurface.withValues(alpha: .7)),
              ),
            ]),
          ]),
        ),
      ),
      ),
    );
  }

  static Widget _reel(ColorScheme scheme, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: scheme.onSurface.withValues(alpha: .3), width: 2),
        ),
        child: Center(
          child: Container(
            width: size * .3,
            height: size * .3,
            decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: .25),
                shape: BoxShape.circle),
          ),
        ),
      );

  static String _clock(int ms) {
    final total = (ms / 1000).round().clamp(0, 359999);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
