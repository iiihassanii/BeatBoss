import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/monochrome_theme.dart';
import '../../lyrics/lyrics_screen.dart';
import '../../shared/marquee_text.dart';
import '../../shared/media_card.dart' show CoverArt;
import '../player_seekbar.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/live_player_shortcuts.dart';
import '../../shared/continuity/now_playing_journey.dart';

String _monoFmt(Duration d) {
  final minutes = d.inMinutes;
  final seconds = d.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String _loopLabel(LoopMode loop) => switch (loop) {
      LoopMode.off => 'REP OFF',
      LoopMode.all => 'REP ALL',
      LoopMode.one => 'REP ONE',
    };

Widget _monoArt(String? url, String seed, double size, {required bool isDark}) {
  return Container(
    decoration: BoxDecoration(
      border: Border.all(color: MonochromeTheme.border(isDark)),
      borderRadius: BorderRadius.circular(MonochromeTheme.radiusSmall),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(MonochromeTheme.radiusSmall),
      child: SizedBox(
        width: size,
        height: size,
        child: CoverArt(
          imageUrl: url,
          seed: seed,
          cacheWidth: (size * 3).round(),
          iconSize: size * .32,
        ),
      ),
    ),
  );
}

/// Monochrome mini bar: a compact index line with an explicit play state and a
/// leading marker for the current track.
class MonochromeMobileMiniBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;

  const MonochromeMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final muted = MonochromeTheme.mutedText(isDark);
    final ink = MonochromeTheme.ink(isDark);
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);

    return Material(
      color: MonochromeTheme.sidebarBackground(isDark),
      child: InkWell(
        onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
        child: Column(
          children: [
            Container(height: 1, color: MonochromeTheme.border(isDark)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(
                      MonochromeTheme.marker,
                      style: MonochromeTheme.displayStyle(
                        isDark: isDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _monoArt(track.albumCover, track.title, 32, isDark: isDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            track.title,
                            style: MonochromeTheme.displayStyle(
                              isDark: isDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MonochromeTheme.metaStyle(
                              isDark: isDark,
                              fontSize: 9.5,
                              letterSpacing: 0.6,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MonochromeTag(
                      isPlaying ? 'PLAYING' : 'PAUSED',
                      isDark: isDark,
                      selected: isPlaying,
                    ),
                    const SizedBox(width: 8),
                    InkResponse(
                      onTap: player.togglePlayPause,
                      radius: 20,
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: ink),
                          borderRadius: BorderRadius.circular(
                            MonochromeTheme.radiusSmall,
                          ),
                        ),
                        child: isBuffering
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.4,
                                  color: ink,
                                ),
                              )
                            : Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                                size: 20,
                                color: ink,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Monochrome desktop bar: metadata, timeline and transport with spelled-out
/// shuffle and repeat state.
class MonochromeDesktopBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool isLyricsOpen;
  final VoidCallback onLyricsTap;
  final VoidCallback onCloseLyrics;

  const MonochromeDesktopBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
    required this.isLyricsOpen,
    required this.onLyricsTap,
    required this.onCloseLyrics,
  });

  @override
  Widget build(BuildContext context) {
    final muted = MonochromeTheme.mutedText(isDark);
    final ink = MonochromeTheme.ink(isDark);
    final line = MonochromeTheme.border(isDark);
    final settings = context.watch<SettingsService>();
    final state = context.select<
        AudioPlayerService,
        ({bool isPlaying, bool isBuffering, bool shuffle, LoopMode loop})>(
      (p) => (
        isPlaying: p.isPlaying,
        isBuffering: p.isBuffering,
        shuffle: p.shuffleEnabled,
        loop: p.loopMode,
      ),
    );
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Material(
      color: MonochromeTheme.sidebarBackground(isDark),
      child: Column(
        children: [
          Container(height: 1, color: line),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
                      child: Row(
                        children: [
                          Text(
                            MonochromeTheme.marker,
                            style: MonochromeTheme.displayStyle(
                              isDark: isDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _monoArt(track.albumCover, track.title, 40,
                              isDark: isDark),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MarqueeText(
                                  track.title,
                                  style: MonochromeTheme.displayStyle(
                                    isDark: isDark,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    height: 1.2,
                                  ),
                                ),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MonochromeTheme.metaStyle(
                                    isDark: isDark,
                                    fontSize: 9.5,
                                    letterSpacing: 0.6,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PlayerSeekBar(
                            style: settings.seekbarStyle,
                            value: player.sliderValue,
                            bufferedValue: player.bufferedSliderValue,
                            seed: track.id,
                            isDark: isDark,
                            isPlaying: state.isPlaying,
                            accentColor: ink,
                            trackHeight: settings.seekbarHeight,
                            wavyAmplitude: settings.wavyAmplitude,
                            onChanged: player.seekToSlider,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _monoFmt(player.position),
                                style: MonochromeTheme.metaStyle(
                                  isDark: isDark,
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                  color: muted,
                                ),
                              ),
                              Text(
                                _monoFmt(player.duration),
                                style: MonochromeTheme.metaStyle(
                                  isDark: isDark,
                                  fontSize: 9,
                                  letterSpacing: 0.8,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _MonoTextToggle(
                          label: state.shuffle ? 'SHUF ON' : 'SHUF OFF',
                          isDark: isDark,
                          selected: state.shuffle,
                          onTap: player.toggleShuffle,
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Previous',
                          onPressed: player.previousTrack,
                          icon: Icon(Icons.skip_previous, size: 22, color: ink),
                        ),
                        InkResponse(
                          onTap: player.togglePlayPause,
                          radius: 22,
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(
                                MonochromeTheme.radiusSmall,
                              ),
                            ),
                            child: state.isBuffering
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.6,
                                      color: MonochromeTheme.scaffoldBackground(
                                          isDark),
                                    ),
                                  )
                                : Icon(
                                    state.isPlaying
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                    size: 24,
                                    color: MonochromeTheme.scaffoldBackground(
                                        isDark),
                                  ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Next',
                          onPressed: player.nextTrack,
                          icon: Icon(Icons.skip_next, size: 22, color: ink),
                        ),
                        _MonoTextToggle(
                          label: _loopLabel(state.loop),
                          isDark: isDark,
                          selected: state.loop != LoopMode.off,
                          onTap: player.toggleLoop,
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Favourite',
                          onPressed: () => context
                              .read<LocalLibraryService>()
                              .toggleFavourite(track),
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            size: 16,
                            color: ink,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Lyrics',
                          onPressed: isLyricsOpen ? onCloseLyrics : onLyricsTap,
                          icon: Icon(
                            Icons.lyrics_outlined,
                            size: 16,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonoTextToggle extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool selected;
  final VoidCallback onTap;

  const _MonoTextToggle({
    required this.label,
    required this.isDark,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = MonochromeTheme.ink(isDark);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? ink : MonochromeTheme.border(isDark),
          ),
          borderRadius: BorderRadius.circular(MonochromeTheme.radiusSmall),
        ),
        child: Text(
          label,
          style: MonochromeTheme.metaStyle(
            isDark: isDark,
            fontSize: 8.5,
            letterSpacing: 0.8,
            color: selected ? ink : MonochromeTheme.mutedText(isDark),
          ),
        ),
      ),
    );
  }
}

/// Opens the Monochrome Now Playing surface (Lyrics Focus player).
void showMonochromeExpandedPlayer(BuildContext context) {
  final viewPadding = MediaQuery.viewPaddingOf(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetContext).pop(),
      child: _MonochromeNowPlaying(
        topInset: viewPadding.top,
        bottomInset: viewPadding.bottom,
      ),
    ),
  );
}

class _MonochromeNowPlaying extends StatelessWidget {
  final double topInset;
  final double bottomInset;

  const _MonochromeNowPlaying({
    required this.topInset,
    required this.bottomInset,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final ink = MonochromeTheme.ink(isDark);
    final muted = MonochromeTheme.mutedText(isDark);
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
          List<LyricLine> lyrics,
          int activeLyric,
        })>(
      (p) => (
        track: p.currentTrack,
        isPlaying: p.isPlaying,
        isBuffering: p.isBuffering,
        shuffle: p.shuffleEnabled,
        loop: p.loopMode,
        duration: p.duration,
        lyrics: p.lyrics,
        activeLyric: p.currentLyricIndex,
      ),
    );
    final track = snap.track;
    if (track == null) return const SizedBox.shrink();
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Scaffold(
      backgroundColor: MonochromeTheme.scaffoldBackground(isDark),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            (topInset > 0 ? topInset : 12) + 6,
            18,
            (bottomInset > 0 ? bottomInset : 12) + 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkResponse(
                    onTap: () => Navigator.of(context).maybePop(),
                    radius: 20,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.keyboard_arrow_down,
                          size: 24, color: ink),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'LYRICS FOCUS',
                    style: MonochromeTheme.metaStyle(
                      isDark: isDark,
                      fontSize: 9.5,
                      color: muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _monoArt(track.albumCover, track.title, 64, isDark: isDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MonochromeTheme.displayStyle(
                            isDark: isDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MonochromeTheme.metaStyle(
                            isDark: isDark,
                            fontSize: 10,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  MonochromeTag(
                    snap.isPlaying ? 'PLAYING' : 'PAUSED',
                    isDark: isDark,
                    selected: snap.isPlaying,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: MonochromeTheme.border(isDark)),
              Expanded(
                child: _MonochromeLyricBlock(
                  isDark: isDark,
                  lyrics: snap.lyrics,
                  activeIndex: snap.activeLyric,
                  fallbackTitle: track.title,
                  fallbackArtist: track.artist,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const LyricsScreen(),
                  ),
                ),
              ),
              Container(height: 1, color: MonochromeTheme.border(isDark)),
              const SizedBox(height: 8),
              ValueListenableBuilder<Duration>(
                valueListenable: player.positionNotifier,
                builder: (_, position, __) => Column(
                  children: [
                    PlayerSeekBar(
                      style: settings.seekbarStyle,
                      value: player.sliderValue,
                      bufferedValue: player.bufferedSliderValue,
                      seed: track.id,
                      isDark: isDark,
                      isPlaying: snap.isPlaying,
                      accentColor: ink,
                      trackHeight: settings.seekbarHeight,
                      wavyAmplitude: settings.wavyAmplitude,
                      onChanged: player.seekToSlider,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _monoFmt(position),
                          style: MonochromeTheme.metaStyle(
                            isDark: isDark,
                            fontSize: 9.5,
                            color: muted,
                          ),
                        ),
                        Text(
                          '-${_monoFmt(snap.duration - position)}',
                          style: MonochromeTheme.metaStyle(
                            isDark: isDark,
                            fontSize: 9.5,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MonoTextToggle(
                    label: snap.shuffle ? 'SHUF ON' : 'SHUF OFF',
                    isDark: isDark,
                    selected: snap.shuffle,
                    onTap: player.toggleShuffle,
                  ),
                  IconButton(
                    tooltip: 'Previous',
                    onPressed: player.previousTrack,
                    icon: Icon(Icons.skip_previous, size: 30, color: ink),
                  ),
                  InkResponse(
                    onTap: player.togglePlayPause,
                    radius: 32,
                    child: Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: ink,
                        borderRadius: BorderRadius.circular(
                          MonochromeTheme.radius,
                        ),
                      ),
                      child: snap.isBuffering
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MonochromeTheme.scaffoldBackground(
                                    isDark),
                              ),
                            )
                          : Icon(
                              snap.isPlaying ? Icons.pause : Icons.play_arrow,
                              size: 32,
                              color: MonochromeTheme.scaffoldBackground(isDark),
                            ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next',
                    onPressed: player.nextTrack,
                    icon: Icon(Icons.skip_next, size: 30, color: ink),
                  ),
                  _MonoTextToggle(
                    label: _loopLabel(snap.loop),
                    isDark: isDark,
                    selected: snap.loop != LoopMode.off,
                    onTap: player.toggleLoop,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  InkWell(
                    onTap: () => context
                        .read<LocalLibraryService>()
                        .toggleFavourite(track),
                    child: MonochromeTag(
                      isFav ? 'SAVED' : 'SAVE',
                      isDark: isDark,
                      selected: isFav,
                    ),
                  ),
                  const SizedBox(width: 8),
                  LivePlayerShortcuts(
                    color: muted,
                    liked: isFav,
                    onFavourite: () => context
                        .read<LocalLibraryService>()
                        .toggleFavourite(track),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The lyric block is the centre of the Monochrome player: three lines, the
/// active one in the heaviest weight. Without lyrics the track itself carries
/// the page typographically.
class _MonochromeLyricBlock extends StatelessWidget {
  final bool isDark;
  final List<LyricLine> lyrics;
  final int activeIndex;
  final String fallbackTitle;
  final String fallbackArtist;
  final VoidCallback onTap;

  const _MonochromeLyricBlock({
    required this.isDark,
    required this.lyrics,
    required this.activeIndex,
    required this.fallbackTitle,
    required this.fallbackArtist,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = MonochromeTheme.ink(isDark);
    final muted = MonochromeTheme.mutedText(isDark);

    if (lyrics.isEmpty) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'NO LYRICS',
                  style: MonochromeTheme.metaStyle(
                    isDark: isDark,
                    fontSize: 10,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  fallbackTitle.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: MonochromeTheme.displayStyle(
                    isDark: isDark,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    height: 1.1,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  fallbackArtist,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MonochromeTheme.metaStyle(
                    isDark: isDark,
                    fontSize: 11,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final index = activeIndex.clamp(0, lyrics.length - 1).toInt();
    final previous = index > 0 ? lyrics[index - 1].text.trim() : '';
    final current = lyrics[index].text.trim();
    final next = index + 1 < lyrics.length ? lyrics[index + 1].text.trim() : '';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                previous.isEmpty ? ' ' : previous,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: MonochromeTheme.bodyStyle(
                  isDark: isDark,
                  fontSize: 13,
                  color: muted.withValues(alpha: .55),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                current.isEmpty ? '\u2022\u2022\u2022' : current,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: MonochromeTheme.displayStyle(
                  isDark: isDark,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.25,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                next.isEmpty ? ' ' : next,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: MonochromeTheme.bodyStyle(
                  isDark: isDark,
                  fontSize: 13,
                  color: muted.withValues(alpha: .55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
