import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable, kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/models/player_controls.dart';
import '../../../core/services/addon_service.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/retro_analog_theme.dart';
import '../../lyrics/lyrics_screen.dart';
import '../../queue/queue_screen.dart';
import '../../shared/artist_navigation.dart';
import '../../shared/marquee_text.dart';
import '../../shared/universal_image.dart';
import '../animated_artwork.dart';
import '../artwork_theme.dart';
import '../visualizer_screen.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/playback_motion.dart';
import '../widgets/private_video_backdrop.dart';
import '../../shared/continuity/now_playing_journey.dart';

/// Retro Analog Now Playing: a cassette deck.
///
/// The transport is the identity, so the deck reports real playback state and
/// never fakes it:
///  * playing - both reels turn, the tape pack shifts, the counter runs;
///  * paused - the reels hold the exact angle they stopped at;
///  * buffering - the reels stay still and the deck prints "CUEING";
///  * reduced motion - the reels never turn and no surface cross-fades, while
///    the counter, the tape window and the dial still show the true position.
void showRetroAnalogExpandedPlayer(BuildContext context) {
  final outerPad = MediaQuery.viewPaddingOf(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetCtx).pop(),
      child: _RetroAnalogPlayerSheet(
        topInset: outerPad.top,
        bottomInset: outerPad.bottom,
      ),
    ),
  );
}

/// The cassette strip used while music plays. Keeps the same information as the
/// shared mini player and the same two transport actions.
class RetroAnalogMobileMiniBar extends StatelessWidget {
  const RetroAnalogMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
  });

  final Track track;
  final AudioPlayerService player;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final rule = RetroAnalogTheme.rule(isDark);
    final ink = RetroAnalogTheme.paperInk(isDark);
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);

    return Material(
      color: RetroAnalogTheme.sidebarBackground(isDark),
      child: GestureDetector(
        onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: rule, width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<Duration>(
                valueListenable: player.positionNotifier,
                builder: (_, pos, __) {
                  final total = player.duration.inMilliseconds;
                  final frac = total > 0
                      ? (pos.inMilliseconds / total).clamp(0.0, 1.0)
                      : 0.0;
                  return SizedBox(
                    height: 2,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (frac * 1000).round().clamp(0, 1000),
                          child: ColoredBox(color: accent),
                        ),
                        Expanded(
                          flex: 1000 - (frac * 1000).round().clamp(0, 1000),
                          child: ColoredBox(color: rule),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 34,
                        decoration: BoxDecoration(
                          color: RetroAnalogTheme.tapeWindow(isDark),
                          borderRadius:
                              BorderRadius.circular(RetroAnalogTheme.radius),
                          border: Border.all(color: rule, width: 1),
                        ),
                        child: Center(
                          child: _Reel(
                            diameter: 20,
                            packFraction: .8,
                            isDark: isDark,
                            spinning: isPlaying && !isBuffering,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MarqueeText(
                              track.title,
                              style: RetroAnalogTheme.displayStyle(
                                isDark: isDark,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              isBuffering
                                  ? 'CUEING'
                                  : isPlaying
                                      ? track.artist
                                      : 'PAUSED · ${track.artist}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: RetroAnalogTheme.labelStyle(
                                isDark: isDark,
                                fontSize: 10,
                                color: isBuffering ? accent : ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: isPlaying ? 'Pause' : 'Play',
                        onPressed: player.togglePlayPause,
                        icon: Icon(
                          isBuffering
                              ? Icons.hourglass_empty_rounded
                              : isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                          color: ink,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: player.nextTrack,
                        icon: Icon(Icons.skip_next_rounded, color: ink),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RetroAnalogPlayerSheet extends StatelessWidget {
  const _RetroAnalogPlayerSheet({
    required this.topInset,
    required this.bottomInset,
  });

  final double topInset;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final accent = Theme.of(context).colorScheme.primary;
    final rule = RetroAnalogTheme.rule(isDark);
    final ink = RetroAnalogTheme.paperInk(isDark);
    final muted = RetroAnalogTheme.mutedText(isDark);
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
    final spinning = snap.isPlaying && !snap.isBuffering;

    return ArtworkTheme(
      imageUrl: track.displayImage,
      enabled: settings.useDynamicPlayerColors,
      builder: (context, artScheme) {
        final routePad = MediaQuery.viewPaddingOf(context);
        final effectiveTop = (topInset > 0 ? topInset : routePad.top) + 18.0;
        final effectiveBottom =
            (bottomInset > 0 ? bottomInset : routePad.bottom) + 12.0;
        return Scaffold(
          backgroundColor: RetroAnalogTheme.scaffoldBackground(isDark),
          body: Stack(
            children: [
              Positioned.fill(
                child: PrivateVideoBackdrop(
                  track: track,
                  playing: snap.isPlaying,
                  isDark: isDark,
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _PaperGrainPainter(
                      color: isDark
                          ? const Color(0xFFF2E3C8)
                          : const Color(0xFF2A2018),
                    ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    effectiveTop.clamp(22.0, 96.0),
                    18,
                    effectiveBottom.clamp(12.0, 88.0),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide =
                          constraints.maxWidth > constraints.maxHeight;
                      final deck = _CassetteDeck(
                        isDark: isDark,
                        accent: accent,
                        spinning: spinning,
                        isBuffering: snap.isBuffering,
                        duration: snap.duration,
                        position: player.positionNotifier,
                      );
                      final plate = _LabelPlate(
                        isDark: isDark,
                        title: track.title,
                        artist: track.artist,
                        accent: accent,
                        isFavourite: isFav,
                        onFavourite: () => context
                            .read<LocalLibraryService>()
                            .toggleFavourite(
                              track,
                              addonService: context.read<AddonService>(),
                            ),
                        onClose: () => Navigator.pop(context),
                      );
                      final controls = _DeckControls(
                        isDark: isDark,
                        accent: accent,
                        snap: snap,
                        player: player,
                        artworkSwipe: settings.trackSwipe,
                        trackKey: track.id,
                      );

                      if (wide) {
                        final deckWidth =
                            (constraints.maxWidth * .46).clamp(180.0, 380.0);
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(width: deckWidth, child: deck),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  plate,
                                  const SizedBox(height: 12),
                                  Expanded(child: controls),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      final deckHeight =
                          (constraints.maxHeight * .30).clamp(120.0, 260.0);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          plate,
                          const SizedBox(height: 10),
                          SizedBox(height: deckHeight, child: deck),
                          const SizedBox(height: 10),
                          Expanded(child: controls),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The paper label plate: sleeve title, printed artist line and the two small
/// utility actions that belong to the deck, not to the transport.
class _LabelPlate extends StatelessWidget {
  const _LabelPlate({
    required this.isDark,
    required this.title,
    required this.artist,
    required this.accent,
    required this.isFavourite,
    required this.onFavourite,
    required this.onClose,
  });

  final bool isDark;
  final String title;
  final String artist;
  final Color accent;
  final bool isFavourite;
  final VoidCallback onFavourite;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final paperInk = RetroAnalogTheme.paperInk(isDark);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: RetroAnalogTheme.paper(isDark),
        borderRadius: RetroAnalogTheme.borderRadius,
        border: Border.all(color: RetroAnalogTheme.rule(isDark), width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SIDE A · 33⅓ RPM',
                  style: RetroAnalogTheme.labelStyle(
                    isDark: isDark,
                    fontSize: 9.5,
                    color: paperInk.withValues(alpha: .72),
                  ),
                ),
                const SizedBox(height: 3),
                MarqueeText(
                  title,
                  style: RetroAnalogTheme.displayStyle(
                    isDark: isDark,
                    fontSize: 19,
                    color: paperInk,
                  ),
                ),
                const SizedBox(height: 2),
                ClickableArtistText(
                  artist,
                  maxLines: 1,
                  style: RetroAnalogTheme.displayStyle(
                    isDark: isDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    fontStyle: FontStyle.italic,
                    color: paperInk.withValues(alpha: .78),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: isFavourite ? 'Remove from favourites' : 'Add to favourites',
            onPressed: onFavourite,
            icon: Icon(
              isFavourite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 20,
              color: isFavourite ? accent : paperInk,
            ),
          ),
          IconButton(
            tooltip: 'Close player',
            onPressed: onClose,
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: paperInk),
          ),
        ],
      ),
    );
  }
}

/// Everything below the cassette: artwork, counter, dial and transport keys.
class _DeckControls extends StatelessWidget {
  const _DeckControls({
    required this.isDark,
    required this.accent,
    required this.snap,
    required this.player,
    required this.artworkSwipe,
    required this.trackKey,
  });

  final bool isDark;
  final Color accent;
  final ({
    Track? track,
    bool isPlaying,
    bool isBuffering,
    bool shuffle,
    LoopMode loop,
    Duration duration,
  }) snap;
  final AudioPlayerService player;
  final TrackSwipe artworkSwipe;
  final String trackKey;

  @override
  Widget build(BuildContext context) {
    final track = snap.track!;
    final settings = context.watch<SettingsService>();
    final ink = RetroAnalogTheme.paperInk(isDark);
    final muted = RetroAnalogTheme.mutedText(isDark);
    final rule = RetroAnalogTheme.rule(isDark);
    final playing = snap.isPlaying && !snap.isBuffering;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: ArtworkSwipeDeck(
              trackKey: trackKey,
              swipe: artworkSwipe,
              onNext: player.nextTrack,
              onPrevious: player.previousTrack,
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: RetroAnalogTheme.surfaceRaised(isDark),
                    borderRadius: RetroAnalogTheme.borderRadius,
                    border: Border.all(color: rule, width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: AnimatedArtworkScope(
                      track: track,
                      enabled: settings.animatedCoverArt,
                      isPlaying: snap.isPlaying,
                      builder: (context, videoCtrl) => Stack(
                        fit: StackFit.expand,
                        children: [
                          _Sleeve(url: track.displayImage, isDark: isDark),
                          AnimatedArtworkSurface(
                            controller: videoCtrl,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<Duration>(
          valueListenable: player.positionNotifier,
          builder: (_, pos, __) {
            final totalMs = snap.duration.inMilliseconds;
            final frac = totalMs > 0
                ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0)
                : 0.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TapeDial(
                  fraction: frac,
                  isDark: isDark,
                  accent: accent,
                  enabled: totalMs > 0,
                  onSeek: totalMs > 0
                      ? (p) => player.seekTo(
                          Duration(milliseconds: (p * totalMs).round()))
                      : null,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(pos),
                        style: RetroAnalogTheme.valueStyle(
                            isDark: isDark, color: muted)),
                    Text(
                      snap.isBuffering
                          ? 'CUEING'
                          : playing
                              ? 'PLAYING'
                              : 'PAUSED',
                      style: RetroAnalogTheme.labelStyle(
                        isDark: isDark,
                        fontSize: 9.5,
                        color: snap.isBuffering ? accent : ink,
                      ),
                    ),
                    Text(_fmtRemaining(pos, snap.duration),
                        style: RetroAnalogTheme.valueStyle(
                            isDark: isDark, color: muted)),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _DeckToggle(
              label: 'SHUFFLE',
              on: snap.shuffle,
              isDark: isDark,
              accent: accent,
              onTap: player.toggleShuffle,
            ),
            const SizedBox(width: 8),
            _DeckToggle(
              label: snap.loop == LoopMode.one
                  ? 'REPEAT ONE'
                  : snap.loop == LoopMode.all
                      ? 'REPEAT ALL'
                      : 'REPEAT OFF',
              on: snap.loop != LoopMode.off,
              isDark: isDark,
              accent: accent,
              onTap: player.toggleLoop,
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Lyrics',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const LyricsScreen(),
              ),
              icon: Icon(Icons.lyrics_outlined, size: 20, color: muted),
            ),
            IconButton(
              tooltip: 'Queue',
              onPressed: () => QueueScreen.open(context),
              icon: Icon(Icons.queue_music_rounded, size: 21, color: muted),
            ),
            if (!kIsWeb)
              IconButton(
                tooltip: 'Visualiser',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const VisualizerScreen()),
                ),
                icon: Icon(Icons.graphic_eq_rounded, size: 20, color: muted),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _PianoKey(
                isDark: isDark,
                icon: Icons.skip_previous_rounded,
                semanticLabel: 'Previous track',
                onTap: player.previousTrack,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _PianoKey(
                isDark: isDark,
                accent: accent,
                primary: true,
                icon: snap.isBuffering
                    ? Icons.hourglass_empty_rounded
                    : snap.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                semanticLabel: snap.isPlaying ? 'Pause' : 'Play',
                onTap: player.togglePlayPause,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PianoKey(
                isDark: isDark,
                icon: Icons.skip_next_rounded,
                semanticLabel: 'Next track',
                onTap: player.nextTrack,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Cassette shell with the two reels and the tape window. The tape pack radius
/// follows the real position, so the deck is readable even when motion is off.
class _CassetteDeck extends StatelessWidget {
  const _CassetteDeck({
    required this.isDark,
    required this.accent,
    required this.spinning,
    required this.isBuffering,
    required this.duration,
    required this.position,
  });

  final bool isDark;
  final Color accent;
  final bool spinning;
  final bool isBuffering;
  final Duration duration;
  final ValueListenable<Duration> position;

  @override
  Widget build(BuildContext context) {
    final metal = RetroAnalogTheme.metal(isDark);
    final rule = RetroAnalogTheme.rule(isDark);
    final ink = RetroAnalogTheme.paperInk(isDark);

    return ValueListenableBuilder<Duration>(
      valueListenable: position,
      builder: (_, pos, __) {
        final total = duration.inMilliseconds;
        final frac = total > 0
            ? (pos.inMilliseconds / total).clamp(0.0, 1.0)
            : 0.0;
        return Container(
          decoration: BoxDecoration(
            color: RetroAnalogTheme.surfaceRaised(isDark),
            borderRadius: RetroAnalogTheme.borderRadius,
            border: Border.all(color: metal, width: 1.6),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              // Printed top strip of the cassette label.
              Container(
                height: 18,
                decoration: BoxDecoration(
                  color: RetroAnalogTheme.paper(isDark),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: rule, width: .8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text('BEATBOSS',
                        style: RetroAnalogTheme.labelStyle(
                            isDark: isDark, fontSize: 8, color: ink)),
                    const Spacer(),
                    Text(isBuffering ? 'CUE' : spinning ? 'RUN' : 'STOP',
                        style: RetroAnalogTheme.labelStyle(
                          isDark: isDark,
                          fontSize: 8,
                          color: spinning ? accent : ink,
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: RetroAnalogTheme.tapeWindow(isDark),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: metal, width: 1),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) => Center(
                            child: _Reel(
                              diameter: c.maxHeight.clamp(24.0, 96.0),
                              packFraction: 1 - .45 * frac,
                              isDark: isDark,
                              spinning: spinning,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 46,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 5,
                              decoration: BoxDecoration(
                                color: rule,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${(frac * 100).round().toString().padLeft(2, '0')}%',
                              style: RetroAnalogTheme.valueStyle(
                                isDark: isDark,
                                fontSize: 9.5,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) => Center(
                            child: _Reel(
                              diameter: c.maxHeight.clamp(24.0, 96.0),
                              packFraction: .55 + .45 * frac,
                              isDark: isDark,
                              spinning: spinning,
                              clockwise: false,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // The head block: a printed strip under the tape window.
              Container(
                height: 12,
                decoration: BoxDecoration(
                  color: metal.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: rule, width: .8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: ink.withValues(alpha: .5),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Reel extends StatelessWidget {
  const _Reel({
    required this.diameter,
    required this.packFraction,
    required this.isDark,
    required this.spinning,
    this.clockwise = true,
  });

  final double diameter;
  final double packFraction;
  final bool isDark;
  final bool spinning;
  final bool clockwise;

  @override
  Widget build(BuildContext context) {
    return PlaybackSpin(
      playing: spinning,
      clockwise: clockwise,
      period: const Duration(milliseconds: 2600),
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: CustomPaint(
          painter: _ReelPainter(
            packFraction: packFraction.clamp(.2, 1.0),
            tape: isDark ? const Color(0xFF3A2B1D) : const Color(0xFF6B5539),
            hub: RetroAnalogTheme.metal(isDark),
            ink: RetroAnalogTheme.paperInk(isDark),
          ),
        ),
      ),
    );
  }
}

class _ReelPainter extends CustomPainter {
  _ReelPainter({
    required this.packFraction,
    required this.tape,
    required this.hub,
    required this.ink,
  });

  final double packFraction;
  final Color tape;
  final Color hub;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final pack = r * packFraction;

    canvas.drawCircle(center, pack, Paint()..color = tape);
    canvas.drawCircle(
      center,
      pack,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ink.withValues(alpha: .18),
    );
    canvas.drawCircle(center, r * .34, Paint()..color = hub.withValues(alpha: .9));
    canvas.drawCircle(center, r * .34, Paint()..color = ink.withValues(alpha: .35));

    final spoke = Paint()
      ..color = ink.withValues(alpha: .55)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = i * 3.141592653589793 / 3;
      final inner = Offset(
        center.dx + r * .16 * math.cos(a),
        center.dy + r * .16 * math.sin(a),
      );
      final outer = Offset(
        center.dx + (pack - r * .06) * math.cos(a),
        center.dy + (pack - r * .06) * math.sin(a),
      );
      canvas.drawLine(inner, outer, spoke);
    }
    canvas.drawCircle(
      center,
      r * .1,
      Paint()..color = hub.withValues(alpha: .95),
    );
  }

  @override
  bool shouldRepaint(_ReelPainter old) =>
      old.packFraction != packFraction ||
      old.tape != tape ||
      old.hub != hub ||
      old.ink != ink;
}

/// Physical dial: ticks along a printed scale with a knob you turn. The seek is
/// committed on release so a drag does not restart the stream on every frame.
class _TapeDial extends StatefulWidget {
  const _TapeDial({
    required this.fraction,
    required this.isDark,
    required this.accent,
    required this.enabled,
    required this.onSeek,
  });

  final double fraction;
  final bool isDark;
  final Color accent;
  final bool enabled;
  final ValueChanged<double>? onSeek;

  @override
  State<_TapeDial> createState() => _TapeDialState();
}

class _TapeDialState extends State<_TapeDial> {
  double? _drag;

  void _seekAt(double dx, double width) {
    if (width <= 0 || !widget.enabled) return;
    setState(() => _drag = (dx / width).clamp(0.0, 1.0));
  }

  void _commit() {
    final value = _drag;
    if (value == null) return;
    widget.onSeek?.call(value);
    setState(() => _drag = null);
  }

  @override
  Widget build(BuildContext context) {
    final value = (_drag ?? widget.fraction).clamp(0.0, 1.0);
    final rule = RetroAnalogTheme.rule(widget.isDark);
    final ink = RetroAnalogTheme.paperInk(widget.isDark);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 240.0;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _seekAt(d.localPosition.dx, w);
            _commit();
          },
          onHorizontalDragStart: (d) => _seekAt(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _seekAt(d.localPosition.dx, w),
          onHorizontalDragEnd: (_) => _commit(),
          onHorizontalDragCancel: _commit,
          child: Semantics(
            slider: true,
            label: 'Seek',
            value: '${(value * 100).round()} percent',
            child: SizedBox(
              height: 46,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DialPainter(
                        fraction: value,
                        rule: rule,
                        ink: ink,
                        accent: widget.accent,
                        enabled: widget.enabled,
                      ),
                    ),
                  ),
                  Positioned(
                    left: (value * math.max(0.0, w - 14))
                        .clamp(0.0, math.max(0.0, w - 14)),
                    child: Container(
                      width: 14,
                      height: 30,
                      decoration: BoxDecoration(
                        color: widget.accent,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: ink.withValues(alpha: .6)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.fraction,
    required this.rule,
    required this.ink,
    required this.accent,
    required this.enabled,
  });

  final double fraction;
  final Color rule;
  final Color ink;
  final Color accent;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = rule
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      base,
    );

    const step = 9.0;
    final count = (size.width / step).floor().clamp(6, 200);
    final active = (fraction * count).round();
    final tick = Paint()
      ..strokeWidth = 1.2
      ..color = enabled ? ink.withValues(alpha: .45) : rule;
    final live = Paint()
      ..strokeWidth = 1.6
      ..color = accent;
    for (var i = 0; i <= count; i++) {
      final x = i * (size.width / count);
      final tall = i % 5 == 0;
      final h = tall ? 14.0 : 8.0;
      canvas.drawLine(
        Offset(x, size.height / 2 - h / 2),
        Offset(x, size.height / 2 + h / 2),
        i <= active ? live : tick,
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.fraction != fraction ||
      old.rule != rule ||
      old.ink != ink ||
      old.accent != accent ||
      old.enabled != enabled;
}

/// A wide transport key. Pressed state is a real inset so the key reads as
/// physical on both appearances, and it settles instantly under reduced motion.
class _PianoKey extends StatefulWidget {
  const _PianoKey({
    required this.isDark,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.accent,
    this.primary = false,
  });

  final bool isDark;
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final Color? accent;
  final bool primary;

  @override
  State<_PianoKey> createState() => _PianoKeyState();
}

class _PianoKeyState extends State<_PianoKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final ink = RetroAnalogTheme.paperInk(widget.isDark);
    final accent = widget.accent ?? Theme.of(context).colorScheme.primary;
    final rule = RetroAnalogTheme.rule(widget.isDark);
    final fill = widget.primary
        ? accent
        : RetroAnalogTheme.paper(widget.isDark);
    final fg = widget.primary ? Colors.white : ink;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: themeTransition(
            context,
            const Duration(milliseconds: 90),
          ),
          height: 52,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: RetroAnalogTheme.borderRadius,
            border: Border.all(color: rule, width: 1.2),
            boxShadow: _down
                ? const []
                : [
                    BoxShadow(
                      color: ink.withValues(alpha: .22),
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
          child: Icon(widget.icon, size: widget.primary ? 28 : 24, color: fg),
        ),
      ),
    );
  }
}

class _DeckToggle extends StatelessWidget {
  const _DeckToggle({
    required this.label,
    required this.on,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool on;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = RetroAnalogTheme.paperInk(isDark);
    return Semantics(
      button: true,
      toggled: on,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: on
                ? accent.withValues(alpha: .18)
                : RetroAnalogTheme.surfaceRaised(isDark),
            borderRadius: RetroAnalogTheme.borderRadius,
            border: Border.all(
              color: on ? accent : RetroAnalogTheme.rule(isDark),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                on ? Icons.circle : Icons.circle_outlined,
                size: 8,
                color: on ? accent : ink.withValues(alpha: .5),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: RetroAnalogTheme.labelStyle(
                  isDark: isDark,
                  fontSize: 8.5,
                  color: on ? ink : RetroAnalogTheme.mutedText(isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sleeve extends StatelessWidget {
  const _Sleeve({required this.url, required this.isDark});

  final String? url;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: RetroAnalogTheme.surfaceRaised(isDark),
      child: Center(
        child: Icon(
          Icons.album_rounded,
          size: 34,
          color: RetroAnalogTheme.mutedText(isDark),
        ),
      ),
    );
    final src = url;
    if (src == null || src.isEmpty) return placeholder;
    return AppArtworkImage(
      imageUrl: src,
      fit: BoxFit.cover,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

class _PaperGrainPainter extends CustomPainter {
  _PaperGrainPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .018)
      ..strokeWidth = 1;
    // Sparse ruling rather than noise: reads as paper stock on both
    // appearances and costs nothing to repaint.
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_PaperGrainPainter old) => old.color != color;
}

String _fmt(Duration d) {
  final total = d.inSeconds;
  final m = total ~/ 60;
  final s = total % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String _fmtRemaining(Duration pos, Duration total) {
  final left = total - pos;
  return left.isNegative ? '-0:00' : '-${_fmt(left)}';
}
