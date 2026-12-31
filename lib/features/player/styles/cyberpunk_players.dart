import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/services/addon_service.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/cyberpunk_theme.dart';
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

/// Cyberpunk Now Playing: an instrument panel over a static grid.
///
/// Motion is deliberate and bounded - one slow scan line while audio runs, no
/// strobing, no flashing, and every state also carries a word so colour is
/// never the only signal:
///  * playing - "PLAYING" with a filled square, one 3.4 s scan pass;
///  * paused - "PAUSED" with a hollow square, scan parked at centre;
///  * buffering - "CUEING", scan parked, transport dimmed but usable;
///  * reduced motion - no scan at all; the state word, the segmented seek and
///    the active frame carry the same information.
void showCyberpunkExpandedPlayer(BuildContext context) {
  final outerPad = MediaQuery.viewPaddingOf(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetCtx).pop(),
      child: _CyberpunkPlayerSheet(
        topInset: outerPad.top,
        bottomInset: outerPad.bottom,
      ),
    ),
  );
}

/// The docked mini player for this identity: same information and same two
/// transport actions as the shared strip, drawn as a panel.
class CyberpunkMobileMiniBar extends StatelessWidget {
  const CyberpunkMobileMiniBar({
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
    final grid = CyberpunkTheme.grid(isDark);
    final fg = CyberpunkTheme.bodyText(isDark);
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);

    return Material(
      color: CyberpunkTheme.sidebarBackground(isDark),
      child: GestureDetector(
        onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: grid, width: 1)),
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
                          child: ColoredBox(color: grid),
                        ),
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
                  child: Row(
                    children: [
                      _MiniFrame(
                        isDark: isDark,
                        accent: accent,
                        url: track.displayImage,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MarqueeText(
                              track.title,
                              style: CyberpunkTheme.displayStyle(
                                isDark: isDark,
                                fontSize: 12.5,
                                letterSpacing: .6,
                              ),
                            ),
                            Row(
                              children: [
                                _StateDot(
                                  state: isBuffering
                                      ? _PlayState.cueing
                                      : isPlaying
                                          ? _PlayState.playing
                                          : _PlayState.paused,
                                  accent: accent,
                                  muted: CyberpunkTheme.mutedText(isDark),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: CyberpunkTheme.labelStyle(
                                      isDark: isDark,
                                      fontSize: 9.5,
                                      letterSpacing: .8,
                                    ),
                                  ),
                                ),
                              ],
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
                          color: accent,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: player.nextTrack,
                        icon: Icon(Icons.skip_next_rounded, color: fg),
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

enum _PlayState { playing, paused, cueing }

class _CyberpunkPlayerSheet extends StatelessWidget {
  const _CyberpunkPlayerSheet({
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
    final grid = CyberpunkTheme.grid(isDark);
    final muted = CyberpunkTheme.mutedText(isDark);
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

    final state = snap.isBuffering
        ? _PlayState.cueing
        : snap.isPlaying
            ? _PlayState.playing
            : _PlayState.paused;
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return ArtworkTheme(
      imageUrl: track.displayImage,
      enabled: settings.useDynamicPlayerColors,
      builder: (context, artScheme) {
        final routePad = MediaQuery.viewPaddingOf(context);
        final effectiveTop = (topInset > 0 ? topInset : routePad.top) + 16.0;
        final effectiveBottom =
            (bottomInset > 0 ? bottomInset : routePad.bottom) + 12.0;
        return Scaffold(
          backgroundColor: CyberpunkTheme.scaffoldBackground(isDark),
          body: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _GridPainter(
                      color: grid,
                      accent: accent,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: PrivateVideoBackdrop(
                  track: track,
                  playing: snap.isPlaying,
                  isDark: isDark,
                ),
              ),
              SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    effectiveTop.clamp(20.0, 92.0),
                    16,
                    effectiveBottom.clamp(12.0, 84.0),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide =
                          constraints.maxWidth > constraints.maxHeight;
                      final art = _FramedArt(
                        track: track,
                        isDark: isDark,
                        accent: accent,
                        state: state,
                        playing: snap.isPlaying,
                      );
                      final info = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              _StateChip(
                                state: state,
                                isDark: isDark,
                                accent: accent,
                              ),
                              const Spacer(),
                              if (!kIsWeb)
                                IconButton(
                                  tooltip: 'Visualiser',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const VisualizerScreen(),
                                    ),
                                  ),
                                  icon: Icon(Icons.graphic_eq_rounded,
                                      size: 19, color: muted),
                                ),
                              IconButton(
                                tooltip: 'Close player',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.keyboard_arrow_down_rounded,
                                    color: muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          MarqueeText(
                            track.title,
                            style: CyberpunkTheme.displayStyle(
                              isDark: isDark,
                              fontSize: 20,
                              letterSpacing: .6,
                            ),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: ClickableArtistText(
                                  track.artist,
                                  style: CyberpunkTheme.labelStyle(
                                    isDark: isDark,
                                    fontSize: 11.5,
                                    letterSpacing: 1,
                                    color: muted,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: isFav
                                    ? 'Remove from favourites'
                                    : 'Add to favourites',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => context
                                    .read<LocalLibraryService>()
                                    .toggleFavourite(
                                      track,
                                      addonService: context.read<AddonService>(),
                                    ),
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 19,
                                  color: isFav ? accent : muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );

                      final transport = _CyberTransport(
                        isDark: isDark,
                        accent: accent,
                        snap: snap,
                        player: player,
                      );

                      if (wide) {
                        return Row(
                          children: [
                            Expanded(flex: 5, child: art),
                            const SizedBox(width: 18),
                            Expanded(
                              flex: 6,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  info,
                                  const SizedBox(height: 12),
                                  transport,
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          info,
                          const SizedBox(height: 10),
                          Expanded(child: art),
                          const SizedBox(height: 10),
                          transport,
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

class _CyberTransport extends StatelessWidget {
  const _CyberTransport({
    required this.isDark,
    required this.accent,
    required this.snap,
    required this.player,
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

  @override
  Widget build(BuildContext context) {
    final muted = CyberpunkTheme.mutedText(isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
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
                _SegmentSeek(
                  fraction: frac,
                  isDark: isDark,
                  accent: accent,
                  enabled: totalMs > 0,
                  onSeek: totalMs > 0
                      ? (p) => player.seekTo(
                          Duration(milliseconds: (p * totalMs).round()))
                      : null,
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(pos),
                        style: CyberpunkTheme.valueStyle(
                            isDark: isDark, fontSize: 11, color: muted)),
                    Text(_fmtRemaining(pos, snap.duration),
                        style: CyberpunkTheme.valueStyle(
                            isDark: isDark, fontSize: 11, color: muted)),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _CyberToggle(
                label: 'SHUFFLE',
                on: snap.shuffle,
                isDark: isDark,
                accent: accent,
                onTap: player.toggleShuffle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CyberToggle(
                label: snap.loop == LoopMode.one
                    ? 'LOOP 1'
                    : snap.loop == LoopMode.all
                        ? 'LOOP ALL'
                        : 'LOOP OFF',
                on: snap.loop != LoopMode.off,
                isDark: isDark,
                accent: accent,
                onTap: player.toggleLoop,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _AngularKey(
              isDark: isDark,
              icon: Icons.skip_previous_rounded,
              semanticLabel: 'Previous track',
              onTap: player.previousTrack,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _AngularKey(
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
            _AngularKey(
              isDark: isDark,
              icon: Icons.skip_next_rounded,
              semanticLabel: 'Next track',
              onTap: player.nextTrack,
            ),
            const SizedBox(width: 8),
            _AngularKey(
              isDark: isDark,
              icon: Icons.lyrics_outlined,
              semanticLabel: 'Lyrics',
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const LyricsScreen(),
              ),
            ),
            const SizedBox(width: 8),
            _AngularKey(
              isDark: isDark,
              icon: Icons.queue_music_rounded,
              semanticLabel: 'Queue',
              onTap: () => QueueScreen.open(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// Artwork inside a notched frame with corner brackets and one slow scan pass.
class _FramedArt extends StatelessWidget {
  const _FramedArt({
    required this.track,
    required this.isDark,
    required this.accent,
    required this.state,
    required this.playing,
  });

  final Track track;
  final bool isDark;
  final Color accent;
  final _PlayState state;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final grid = CyberpunkTheme.grid(isDark);
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipPath(
                clipper: CyberpunkTheme.clipper(notch: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: CyberpunkTheme.surfaceRaised(isDark),
                    border: Border.all(
                      color: state == _PlayState.playing ? accent : grid,
                      width: 1.6,
                    ),
                  ),
                  child: AnimatedArtworkScope(
                    track: track,
                    enabled: settings.animatedCoverArt,
                    isPlaying: playing,
                    builder: (context, videoCtrl) => Stack(
                      fit: StackFit.expand,
                      children: [
                        AppArtworkImage(
                          imageUrl: track.displayImage,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Center(
                            child: Icon(
                              Icons.album_rounded,
                              size: 42,
                              color: CyberpunkTheme.mutedText(isDark),
                            ),
                          ),
                        ),
                        AnimatedArtworkSurface(controller: videoCtrl),
                        PlaybackSweep(
                          playing: playing,
                          period: const Duration(milliseconds: 3400),
                          builder: (context, phase) => Align(
                            alignment: Alignment(0, phase * 2 - 1),
                            child: Container(
                              height: 1.5,
                              width: double.infinity,
                              color: accent.withValues(alpha: .55),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Corner brackets: the frame reads as a targeting box even when the
            // scan line is parked.
            for (final corner in const [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Align(
                alignment: corner,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: const Size(26, 26),
                    painter: _BracketPainter(alignment: corner, color: accent),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  _BracketPainter({required this.alignment, required this.color});

  final Alignment alignment;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square;
    final left = alignment.x < 0;
    final top = alignment.y < 0;
    final x = left ? 0.0 : size.width;
    final y = top ? 0.0 : size.height;
    canvas.drawLine(Offset(x, y), Offset(x + (left ? 18 : -18), y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + (top ? 18 : -18)), paint);
  }

  @override
  bool shouldRepaint(_BracketPainter old) =>
      old.alignment != alignment || old.color != color;
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.color,
    required this.accent,
    required this.isDark,
  });

  final Color color;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withValues(alpha: isDark ? .55 : .7)
      ..strokeWidth = 1;
    const step = 34.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    // One heavier horizon so the grid has a focal band instead of tiling flat.
    final horizon = Paint()
      ..color = accent.withValues(alpha: .18)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(0, size.height * .34),
      Offset(size.width, size.height * .34),
      horizon,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.color != color || old.accent != accent || old.isDark != isDark;
}

class _StateChip extends StatelessWidget {
  const _StateChip({
    required this.state,
    required this.isDark,
    required this.accent,
  });

  final _PlayState state;
  final bool isDark;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      _PlayState.playing => 'PLAYING',
      _PlayState.paused => 'PAUSED',
      _PlayState.cueing => 'CUEING',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: CyberpunkTheme.surfaceRaised(isDark),
        border: Border.all(
          color: state == _PlayState.playing
              ? accent
              : CyberpunkTheme.grid(isDark),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StateDot(
            state: state,
            accent: accent,
            muted: CyberpunkTheme.mutedText(isDark),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: CyberpunkTheme.labelStyle(
              isDark: isDark,
              fontSize: 9,
              letterSpacing: 1.4,
              color: state == _PlayState.playing
                  ? CyberpunkTheme.bodyText(isDark)
                  : CyberpunkTheme.mutedText(isDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// State is carried by shape and word as well as colour: filled square when
/// playing, hollow square when paused, half-filled when cueing.
class _StateDot extends StatelessWidget {
  const _StateDot({
    required this.state,
    required this.accent,
    required this.muted,
  });

  final _PlayState state;
  final Color accent;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case _PlayState.playing:
        return SizedBox(
          width: 8,
          height: 8,
          child: ColoredBox(color: accent),
        );
      case _PlayState.paused:
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(border: Border.all(color: muted, width: 1)),
        );
      case _PlayState.cueing:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 3, height: 8, color: accent),
            const SizedBox(width: 2),
            Container(
              width: 3,
              height: 8,
              decoration: BoxDecoration(
                border: Border.all(color: accent, width: .8),
              ),
            ),
          ],
        );
    }
  }
}

/// Segmented seek: 44 blocks, committed on release so a drag is one seek.
class _SegmentSeek extends StatefulWidget {
  const _SegmentSeek({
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
  State<_SegmentSeek> createState() => _SegmentSeekState();
}

class _SegmentSeekState extends State<_SegmentSeek> {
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
    final grid = CyberpunkTheme.grid(widget.isDark);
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
              height: 18,
              child: Row(
                children: [
                  for (var i = 0; i < 44; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 2),
                        child: Container(
                          height: i / 44 < value ? 14 : 8,
                          decoration: BoxDecoration(
                            color: i / 44 < value
                                ? widget.accent
                                : grid,
                          ),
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

class _CyberToggle extends StatelessWidget {
  const _CyberToggle({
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
    return Semantics(
      button: true,
      toggled: on,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on
                ? accent.withValues(alpha: .16)
                : CyberpunkTheme.surfaceRaised(isDark),
            border: Border.all(
              color: on ? accent : CyberpunkTheme.grid(isDark),
              width: 1,
            ),
          ),
          child: Text(
            on ? '$label · ON' : '$label · OFF',
            style: CyberpunkTheme.labelStyle(
              isDark: isDark,
              fontSize: 9,
              letterSpacing: 1.1,
              color: on
                  ? CyberpunkTheme.bodyText(isDark)
                  : CyberpunkTheme.mutedText(isDark),
            ),
          ),
        ),
      ),
    );
  }
}

/// Notched transport key. Pressed state is a 1 px inset with an accent edge, so
/// it stays legible without motion.
class _AngularKey extends StatefulWidget {
  const _AngularKey({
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
  State<_AngularKey> createState() => _AngularKeyState();
}

class _AngularKeyState extends State<_AngularKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent ?? Theme.of(context).colorScheme.primary;
    final grid = CyberpunkTheme.grid(widget.isDark);
    final fill = widget.primary
        ? accent
        : CyberpunkTheme.surfaceRaised(widget.isDark);
    final fg = widget.primary
        ? CyberpunkTheme.onAccent(accent)
        : CyberpunkTheme.bodyText(widget.isDark);

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: Container(
          width: widget.primary ? null : 46,
          height: 48,
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(
              color: _down ? accent : grid,
              width: _down ? 2 : 1,
            ),
          ),
          child: Icon(widget.icon, size: widget.primary ? 26 : 20, color: fg),
        ),
      ),
    );
  }
}

class _MiniFrame extends StatelessWidget {
  const _MiniFrame({
    required this.isDark,
    required this.accent,
    required this.url,
  });

  final bool isDark;
  final Color accent;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: CyberpunkTheme.clipper(notch: 8),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: CyberpunkTheme.surfaceRaised(isDark),
          border: Border.all(color: accent.withValues(alpha: .7), width: 1),
        ),
        child: url.isEmpty
            ? Icon(Icons.album_rounded,
                size: 18, color: CyberpunkTheme.mutedText(isDark))
            : AppArtworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Icon(
                  Icons.album_rounded,
                  size: 18,
                  color: CyberpunkTheme.mutedText(isDark),
                ),
              ),
      ),
    );
  }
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
