import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/models/player_controls.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/soft_controls.dart';
import '../../../core/theme/soft_touch_theme.dart';
import '../../shared/artist_navigation.dart';
import '../../shared/marquee_text.dart';
import '../../shared/track_menu.dart';
import '../../shared/universal_image.dart';
import '../animated_artwork.dart';
import '../visualizer_screen.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/live_player_shortcuts.dart';
import '../widgets/transport_row.dart';
import '../../shared/continuity/now_playing_journey.dart';

String _fmt(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String _fmtRemaining(Duration pos, Duration total) {
  final rem = total - pos;
  if (rem.isNegative) return '-0:00';
  return '-${_fmt(rem)}';
}

Widget _softArt(String url, double size, bool isDark, double radius) {
  final p = SoftTouchTheme.palette(isDark);
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: p.sunken,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: p.separator),
    ),
    clipBehavior: Clip.antiAlias,
    child: url.isNotEmpty
        ? Builder(
            builder: (ctx) => AppArtworkImage(
              imageUrl: url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              memCacheWidth: size >= 150
                  ? null
                  : (size * MediaQuery.devicePixelRatioOf(ctx)).round(),
              errorWidget: (_, __, ___) => Icon(
                Icons.music_note_rounded,
                size: size * .4,
                color: p.secondary,
              ),
            ),
          )
        : Icon(
            Icons.music_note_rounded,
            size: size * .4,
            color: p.secondary,
          ),
  );
}

/// Floating Soft Touch mini player: one warm panel, a thin progress line and
/// two actions. The whole panel is the open gesture; the play disc is its own
/// press target so a thumb never opens the player by accident.
class SoftTouchMobileMiniBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;

  const SoftTouchMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(isDark);
    final accent = Theme.of(context).colorScheme.primary;
    final s = AppStrings.of(context);
    final isPlaying = context.select<AudioPlayerService, bool>(
      (value) => value.isPlaying,
    );
    final isBuffering = context.select<AudioPlayerService, bool>(
      (value) => value.isBuffering,
    );
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Container(
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(SoftTouchTheme.radius),
        border: Border.all(color: p.separator),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .40 : .08),
            blurRadius: 26,
            spreadRadius: -6,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
          splashColor: SoftContrast.mix(accent, p.panel, .10),
          highlightColor: SoftContrast.mix(p.ink, p.panel, .04),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
                  child: Row(
                    children: [
                      _softArt(track.displayImage, 44, isDark, 14),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MarqueeText(
                              track.title,
                              style: SoftTouchTheme.titleStyle(
                                isDark: isDark,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SoftTouchTheme.bodyStyle(
                                isDark: isDark,
                                fontSize: 12.5,
                                color: p.secondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: s.likedSongs,
                        onPressed: () => context
                            .read<LocalLibraryService>()
                            .toggleFavourite(track),
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: isFav
                              ? SoftTouchTheme.accentText(isDark, accent)
                              : p.secondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      SoftPressable(
                        style: SoftTouchTheme.pressStyle(
                          isDark: isDark,
                          accent: accent,
                          cornerRadius: 999,
                          fill: accent,
                        ),
                        onTap: player.togglePlayPause,
                        semanticLabel: isPlaying ? s.pauseLabel : s.playLabel,
                        minTarget: 42,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: 42,
                          height: 42,
                          child: Center(
                            child: isBuffering
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: SoftContrast.on(accent),
                                    ),
                                  )
                                : Icon(
                                    isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 24,
                                    color: SoftContrast.on(accent),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ValueListenableBuilder<Duration>(
                valueListenable: player.positionNotifier,
                builder: (_, pos, __) {
                  final totalMs = player.duration.inMilliseconds;
                  final frac = totalMs > 0
                      ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0)
                      : 0.0;
                  return LinearProgressIndicator(
                    value: frac,
                    minHeight: 3,
                    backgroundColor: p.sunken,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wide Soft Touch player bar: artwork, metadata, transport, one seek line.
class SoftTouchDesktopBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool isLyricsOpen;
  final VoidCallback? onLyricsTap;
  final VoidCallback? onCloseLyrics;

  const SoftTouchDesktopBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
    this.isLyricsOpen = false,
    this.onLyricsTap,
    this.onCloseLyrics,
  });

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(isDark);
    final accent = Theme.of(context).colorScheme.primary;
    final s = AppStrings.of(context);
    final isPlaying = context.select<AudioPlayerService, bool>(
      (value) => value.isPlaying,
    );
    final isBuffering = context.select<AudioPlayerService, bool>(
      (value) => value.isBuffering,
    );
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(SoftTouchTheme.radius),
        border: Border.all(color: p.separator),
      ),
      child: Row(
        children: [
          _softArt(track.displayImage, 48, isDark, 14),
          const SizedBox(width: 14),
          SizedBox(
            width: 190,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  track.title,
                  style: SoftTouchTheme.titleStyle(
                    isDark: isDark,
                    fontSize: 14.5,
                  ),
                ),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SoftTouchTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 12.5,
                    color: p.secondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: s.likedSongs,
            onPressed: () =>
                context.read<LocalLibraryService>().toggleFavourite(track),
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              size: 20,
              color: isFav
                  ? SoftTouchTheme.accentText(isDark, accent)
                  : p.secondary,
            ),
          ),
          TransportRow(
            order: context.select<SettingsService, TransportOrder>(
              (settings) => settings.transportOrder,
            ),
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: player.toggleShuffle,
                tooltip: s.shuffleLabel,
                icon: Icon(Icons.shuffle_rounded, size: 19, color: p.secondary),
              ),
              IconButton(
                onPressed: player.previousTrack,
                tooltip: s.previousLabel,
                icon: Icon(Icons.skip_previous_rounded,
                    size: 26, color: p.ink),
              ),
              SoftPressable(
                style: SoftTouchTheme.pressStyle(
                  isDark: isDark,
                  accent: accent,
                  cornerRadius: 999,
                  fill: accent,
                ),
                onTap: player.togglePlayPause,
                semanticLabel: isPlaying ? s.pauseLabel : s.playLabel,
                minTarget: 40,
                alignment: Alignment.center,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: isBuffering
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: SoftContrast.on(accent),
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 24,
                            color: SoftContrast.on(accent),
                          ),
                  ),
                ),
              ),
              IconButton(
                onPressed: player.nextTrack,
                tooltip: s.nextLabel,
                icon: Icon(Icons.skip_next_rounded, size: 26, color: p.ink),
              ),
              IconButton(
                onPressed: player.toggleLoop,
                tooltip: s.repeatLabel,
                icon: Icon(Icons.repeat_rounded, size: 19, color: p.secondary),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SoftSeekBar(
              player: player,
              isDark: isDark,
              accent: accent,
              compact: true,
            ),
          ),
          IconButton(
            tooltip: s.queue,
            onPressed: () => runPlayerShortcut(context, ExtraControl.queue),
            icon: Icon(Icons.queue_music_rounded, size: 20, color: p.secondary),
          ),
          IconButton(
            tooltip: s.lyrics,
            isSelected: isLyricsOpen,
            onPressed: isLyricsOpen ? onCloseLyrics : onLyricsTap,
            icon: Icon(
              Icons.lyrics_outlined,
              size: 20,
              color: isLyricsOpen
                  ? SoftTouchTheme.accentText(isDark, accent)
                  : p.secondary,
            ),
          ),
          TrackMenuButton(track: track),
        ],
      ),
    );
  }
}

/// Opens the Soft Touch Now Playing screen.
void showSoftTouchExpandedPlayer(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetCtx).pop(),
      child: const _SoftTouchExpandedPlayer(),
    ),
  );
}

class _SoftTouchExpandedPlayer extends StatelessWidget {
  const _SoftTouchExpandedPlayer();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final accent = Theme.of(context).colorScheme.primary;
    final p = SoftTouchTheme.palette(isDark);
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();

    final snap = context.select<
        AudioPlayerService,
        ({
          Track? track,
          bool isPlaying,
          bool isBuffering,
          bool shuffle,
          LoopMode loop,
          Duration duration,
        })>(
      (value) => (
        track: value.currentTrack,
        isPlaying: value.isPlaying,
        isBuffering: value.isBuffering,
        shuffle: value.shuffleEnabled,
        loop: value.loopMode,
        duration: value.duration,
      ),
    );

    final track = snap.track;
    if (track == null) return const SizedBox.shrink();

    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );
    final viewPadding = MediaQuery.viewPaddingOf(context);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            final artSize = landscape
                ? (constraints.maxHeight - 40).clamp(160.0, 360.0)
                : math.max(
                    150.0,
                    math.min(
                      constraints.maxWidth - 64,
                      math.min(420.0, constraints.maxHeight * .42),
                    ),
                  );

            final art = ArtworkSwipeDeck(
              lyricInsets: const EdgeInsets.all(12),
              swipe: settings.trackSwipe,
              trackKey: track.id,
              onNext: player.nextTrack,
              onPrevious: player.previousTrack,
              onDoubleTap: settings.doubleTapCover
                  ? () => context
                      .read<LocalLibraryService>()
                      .toggleFavourite(track)
                  : null,
              child: SizedBox(
                width: artSize,
                height: artSize,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(SoftTouchTheme.cardRadius),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? .46 : .12),
                        blurRadius: 40,
                        spreadRadius: -10,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: AnimatedArtworkScope(
                    track: track,
                    enabled: settings.animatedCoverArt,
                    isPlaying: snap.isPlaying,
                    builder: (context, videoCtrl) => Stack(
                      fit: StackFit.expand,
                      children: [
                        _softArt(
                          track.displayImage,
                          artSize,
                          isDark,
                          SoftTouchTheme.cardRadius,
                        ),
                        AnimatedArtworkSurface(
                          controller: videoCtrl,
                          borderRadius: BorderRadius.circular(
                            SoftTouchTheme.cardRadius,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            final meta = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        track.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SoftTouchTheme.displayStyle(
                          isDark: isDark,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.likedSongs,
                      onPressed: () => context
                          .read<LocalLibraryService>()
                          .toggleFavourite(track),
                      icon: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav
                            ? SoftTouchTheme.accentText(isDark, accent)
                            : p.secondary,
                      ),
                    ),
                  ],
                ),
                ClickableArtistText(
                  track.artist,
                  style: SoftTouchTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 15,
                    color: p.secondary,
                  ),
                ),
                const SizedBox(height: 18),
                _SoftSeekBar(player: player, isDark: isDark, accent: accent),
                const SizedBox(height: 14),
                TransportRow(
                  order: settings.transportOrder,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: player.toggleShuffle,
                tooltip: s.shuffleLabel,
                      icon: Icon(
                        Icons.shuffle_rounded,
                        size: 22,
                        color: snap.shuffle
                            ? SoftTouchTheme.accentText(isDark, accent)
                            : p.secondary,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: player.previousTrack,
                tooltip: s.previousLabel,
                      icon: Icon(Icons.skip_previous_rounded,
                          size: 34, color: p.ink),
                    ),
                    SoftPressable(
                      style: SoftTouchTheme.pressStyle(
                        isDark: isDark,
                        accent: accent,
                        cornerRadius: 999,
                        fill: accent,
                      ),
                      onTap: player.togglePlayPause,
                      semanticLabel:
                          snap.isPlaying ? s.pauseLabel : s.playLabel,
                      minTarget: 66,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: 66,
                        height: 66,
                        child: Center(
                          child: snap.isBuffering
                              ? SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: SoftContrast.on(accent),
                                  ),
                                )
                              : Icon(
                                  snap.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 36,
                                  color: SoftContrast.on(accent),
                                ),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: player.nextTrack,
                tooltip: s.nextLabel,
                      icon: Icon(Icons.skip_next_rounded,
                          size: 34, color: p.ink),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: player.toggleLoop,
                tooltip: s.repeatLabel,
                      icon: Icon(
                        snap.loop == LoopMode.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                        size: 22,
                        color: snap.loop != LoopMode.off
                            ? SoftTouchTheme.accentText(isDark, accent)
                            : p.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: LivePlayerShortcuts(color: p.secondary),
                ),
              ],
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: p.ink, size: 28),
                      ),
                      const Spacer(),
                      if (!kIsWeb)
                        IconButton(
                          tooltip: 'Visualizer',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const VisualizerScreen(),
                            ),
                          ),
                          icon: Icon(Icons.graphic_eq_rounded,
                              size: 20, color: p.secondary),
                        ),
                      TrackMenuButton(track: track),
                    ],
                  ),
                  Expanded(
                    child: landscape
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              art,
                              const SizedBox(width: 28),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(child: meta),
                                ),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                art,
                                const SizedBox(height: 24),
                                meta,
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                  ),
                  if (viewPadding.bottom > 0) const SizedBox(height: 4),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Seek line with a fixed thumb and no track chrome: the soft identity's one
/// progress control.
class _SoftSeekBar extends StatefulWidget {
  final AudioPlayerService player;
  final bool isDark;
  final Color accent;
  final bool compact;

  const _SoftSeekBar({
    required this.player,
    required this.isDark,
    required this.accent,
    this.compact = false,
  });

  @override
  State<_SoftSeekBar> createState() => _SoftSeekBarState();
}

class _SoftSeekBarState extends State<_SoftSeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(widget.isDark);
    final totalMs = widget.player.duration.inMilliseconds;

    return ValueListenableBuilder<Duration>(
      valueListenable: widget.player.positionNotifier,
      builder: (_, pos, __) {
        final value = (_drag ?? pos.inMilliseconds.toDouble())
            .clamp(0.0, totalMs.toDouble());
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: widget.compact ? 4 : 5,
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: widget.compact ? 6 : 7,
                  elevation: 0,
                  pressedElevation: 0,
                ),
                overlayShape: RoundSliderOverlayShape(
                  overlayRadius: widget.compact ? 12 : 16,
                ),
                overlayColor:
                    SoftContrast.mix(widget.accent, p.panel, .16),
              ),
              child: SizedBox(
                height: widget.compact ? 34 : 44,
                child: Slider(
                  value: value,
                  max: totalMs > 0 ? totalMs.toDouble() : 1,
                  onChanged: totalMs > 0
                      ? (next) => setState(() => _drag = next)
                      : null,
                  onChangeEnd: totalMs > 0
                      ? (next) {
                          widget.player
                              .seekTo(Duration(milliseconds: next.round()));
                          setState(() => _drag = null);
                        }
                      : null,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 0 : 4,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _fmt(pos),
                    style: SoftTouchTheme.bodyStyle(
                      isDark: widget.isDark,
                      fontSize: 11.5,
                      color: p.secondary,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    _fmtRemaining(pos, widget.player.duration),
                    style: SoftTouchTheme.bodyStyle(
                      isDark: widget.isDark,
                      fontSize: 11.5,
                      color: p.secondary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
