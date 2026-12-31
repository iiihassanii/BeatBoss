import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/amoled_theme.dart';
import '../../shared/marquee_text.dart';
import '../../shared/media_card.dart' show CoverArt;
import '../player_seekbar.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/live_player_shortcuts.dart';
import '../../shared/continuity/now_playing_journey.dart';

String _amoledFmt(Duration d) {
  final minutes = d.inMinutes;
  final seconds = d.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

Widget _amoledArt(String? url, String seed, double size, double radius) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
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
  );
}

/// AMOLED Black mini bar: true-black strip, a 1.5px progress hairline and one
/// quiet accent. No border, no shadow, no card.
class AmoledMobileMiniBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;

  const AmoledMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AmoledTheme.resolveAccent(
      Theme.of(context).colorScheme.primary,
      isDark,
    );
    final muted = AmoledTheme.mutedText(isDark);
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Material(
      color: AmoledTheme.sidebarBackground(isDark),
      child: InkWell(
        onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
        child: Column(
          children: [
            ValueListenableBuilder<Duration>(
              valueListenable: player.positionNotifier,
              builder: (_, position, __) {
                final total = player.duration.inMilliseconds;
                final fraction = total > 0
                    ? (position.inMilliseconds / total).clamp(0.0, 1.0)
                    : 0.0;
                return LinearProgressIndicator(
                  value: fraction,
                  minHeight: 1.5,
                  backgroundColor: AmoledTheme.separator(isDark),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                );
              },
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _amoledArt(
                      track.albumCover,
                      track.title,
                      40,
                      AmoledTheme.radiusSmall,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            track.title,
                            style: AmoledTheme.displayStyle(
                              isDark: isDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AmoledTheme.bodyStyle(
                              isDark: isDark,
                              fontSize: 11.5,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          context.read<LocalLibraryService>().toggleFavourite(track),
                      tooltip: AppStrings.of(context).likedSongs,
                      icon: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        size: 19,
                        color: isFav ? accent : muted,
                      ),
                    ),
                    const SizedBox(width: 2),
                    InkResponse(
                      onTap: player.togglePlayPause,
                      radius: 20,
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .14),
                          shape: BoxShape.circle,
                        ),
                        child: isBuffering
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: accent,
                                ),
                              )
                            : Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                                size: 22,
                                color: accent,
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

/// AMOLED Black desktop bar: metadata, timeline and transport on one hairline
/// row. Same tokens as the mobile bar.
class AmoledDesktopBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool isLyricsOpen;
  final VoidCallback onLyricsTap;
  final VoidCallback onCloseLyrics;

  const AmoledDesktopBar({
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
    final accent = AmoledTheme.resolveAccent(
      Theme.of(context).colorScheme.primary,
      isDark,
    );
    final muted = AmoledTheme.mutedText(isDark);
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
      color: AmoledTheme.sidebarBackground(isDark),
      child: Column(
        children: [
          ValueListenableBuilder<Duration>(
            valueListenable: player.positionNotifier,
            builder: (_, position, __) {
              final total = player.duration.inMilliseconds;
              final fraction = total > 0
                  ? (position.inMilliseconds / total).clamp(0.0, 1.0)
                  : 0.0;
              return LinearProgressIndicator(
                value: fraction,
                minHeight: 1.5,
                backgroundColor: AmoledTheme.separator(isDark),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              );
            },
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
                      child: Row(
                        children: [
                          _amoledArt(
                            track.albumCover,
                            track.title,
                            44,
                            AmoledTheme.radiusSmall,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MarqueeText(
                                  track.title,
                                  style: AmoledTheme.displayStyle(
                                    isDark: isDark,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AmoledTheme.bodyStyle(
                                    isDark: isDark,
                                    fontSize: 11.5,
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
                            accentColor: accent,
                            trackHeight: settings.seekbarHeight,
                            wavyAmplitude: settings.wavyAmplitude,
                            onChanged: player.seekToSlider,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _amoledFmt(player.position),
                                style: AmoledTheme.bodyStyle(
                                  isDark: isDark,
                                  fontSize: 10,
                                  color: muted,
                                ),
                              ),
                              Text(
                                _amoledFmt(player.duration),
                                style: AmoledTheme.bodyStyle(
                                  isDark: isDark,
                                  fontSize: 10,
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
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Shuffle',
                          onPressed: player.toggleShuffle,
                          icon: Icon(
                            Icons.shuffle,
                            size: 17,
                            color: state.shuffle ? accent : muted,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Previous',
                          onPressed: player.previousTrack,
                          icon: Icon(Icons.skip_previous,
                              size: 22, color: AmoledTheme.ink(isDark)),
                        ),
                        InkResponse(
                          onTap: player.togglePlayPause,
                          radius: 22,
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                            child: state.isBuffering
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.6,
                                      color: accent.computeLuminance() > .45
                                          ? Colors.black
                                          : Colors.white,
                                    ),
                                  )
                                : Icon(
                                    state.isPlaying
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                    size: 24,
                                    color: accent.computeLuminance() > .45
                                        ? Colors.black
                                        : Colors.white,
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
                          icon: Icon(Icons.skip_next,
                              size: 22, color: AmoledTheme.ink(isDark)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          tooltip: 'Repeat',
                          onPressed: player.toggleLoop,
                          icon: Icon(
                            state.loop == LoopMode.one
                                ? Icons.repeat_one
                                : Icons.repeat,
                            size: 17,
                            color: state.loop == LoopMode.off ? muted : accent,
                          ),
                        ),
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
                            size: 17,
                            color: isFav ? accent : muted,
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
                            isLyricsOpen ? Icons.lyrics : Icons.lyrics_outlined,
                            size: 17,
                            color: isLyricsOpen ? accent : muted,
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

/// Opens the AMOLED Black Now Playing surface (Minimal player).
void showAmoledExpandedPlayer(BuildContext context) {
  final viewPadding = MediaQuery.viewPaddingOf(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetContext).pop(),
      child: _AmoledNowPlaying(
        topInset: viewPadding.top,
        bottomInset: viewPadding.bottom,
      ),
    ),
  );
}

class _AmoledNowPlaying extends StatelessWidget {
  final double topInset;
  final double bottomInset;

  const _AmoledNowPlaying({
    required this.topInset,
    required this.bottomInset,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final accent = AmoledTheme.resolveAccent(
      Theme.of(context).colorScheme.primary,
      isDark,
    );
    final muted = AmoledTheme.mutedText(isDark);
    final ink = AmoledTheme.ink(isDark);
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
      (p) => (
        track: p.currentTrack,
        isPlaying: p.isPlaying,
        isBuffering: p.isBuffering,
        shuffle: p.shuffleEnabled,
        loop: p.loopMode,
        duration: p.duration,
      ),
    );
    final track = snap.track;
    if (track == null) return const SizedBox.shrink();
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );
    final onAccent = accent.computeLuminance() > .45 ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: AmoledTheme.scaffoldBackground(isDark),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            (topInset > 0 ? topInset : 12) + 6,
            22,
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
                          size: 26, color: ink),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'NOW PLAYING',
                    style: AmoledTheme.bodyStyle(
                      isDark: isDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.0,
                      color: muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(AmoledTheme.radius),
                        border: Border.all(
                          color: AmoledTheme.separator(isDark),
                          width: AmoledTheme.hairline,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AmoledTheme.radius),
                        child: CoverArt(
                          imageUrl: track.albumCover,
                          seed: track.title,
                          cacheWidth: 900,
                          iconSize: 54,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              MarqueeText(
                track.title,
                style: AmoledTheme.displayStyle(
                  isDark: isDark,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                track.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AmoledTheme.bodyStyle(
                  isDark: isDark,
                  fontSize: 13,
                  color: muted,
                ),
              ),
              const SizedBox(height: 14),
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
                      accentColor: accent,
                      trackHeight: settings.seekbarHeight,
                      wavyAmplitude: settings.wavyAmplitude,
                      onChanged: player.seekToSlider,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _amoledFmt(position),
                          style: AmoledTheme.bodyStyle(
                            isDark: isDark,
                            fontSize: 11,
                            color: muted,
                          ),
                        ),
                        Text(
                          '-${_amoledFmt(snap.duration - position)}',
                          style: AmoledTheme.bodyStyle(
                            isDark: isDark,
                            fontSize: 11,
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
                  IconButton(
                    tooltip: 'Shuffle',
                    onPressed: player.toggleShuffle,
                    icon: Icon(Icons.shuffle,
                        size: 20, color: snap.shuffle ? accent : muted),
                  ),
                  IconButton(
                    tooltip: 'Previous',
                    onPressed: player.previousTrack,
                    icon: Icon(Icons.skip_previous, size: 30, color: ink),
                  ),
                  InkResponse(
                    onTap: player.togglePlayPause,
                    radius: 34,
                    child: Container(
                      width: 62,
                      height: 62,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      child: snap.isBuffering
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: onAccent,
                              ),
                            )
                          : Icon(
                              snap.isPlaying ? Icons.pause : Icons.play_arrow,
                              size: 34,
                              color: onAccent,
                            ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next',
                    onPressed: player.nextTrack,
                    icon: Icon(Icons.skip_next, size: 30, color: ink),
                  ),
                  IconButton(
                    tooltip: 'Repeat',
                    onPressed: player.toggleLoop,
                    icon: Icon(
                      snap.loop == LoopMode.one
                          ? Icons.repeat_one
                          : Icons.repeat,
                      size: 20,
                      color: snap.loop == LoopMode.off ? muted : accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  LivePlayerShortcuts(
                    color: muted,
                    liked: isFav,
                    onFavourite: () => context
                        .read<LocalLibraryService>()
                        .toggleFavourite(track),
                  ),
                  const Spacer(),
                  if (track.albumTitle != null && track.albumTitle!.isNotEmpty)
                    Flexible(
                      child: Text(
                        track.albumTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AmoledTheme.bodyStyle(
                          isDark: isDark,
                          fontSize: 11,
                          color: muted,
                        ),
                      ),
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
