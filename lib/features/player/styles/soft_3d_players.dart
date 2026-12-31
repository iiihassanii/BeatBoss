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
import '../../../core/theme/soft_3d_theme.dart';
import '../../../core/theme/soft_controls.dart';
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

Widget _soft3dArt(String url, double size, bool isDark, double radius) {
  final p = Soft3DTheme.palette(isDark);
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
                Icons.album_rounded,
                size: size * .4,
                color: p.secondary,
              ),
            ),
          )
        : Icon(
            Icons.album_rounded,
            size: size * .4,
            color: p.secondary,
          ),
  );
}

/// Soft 3D mini player: a raised dock. The play control is a raised disc that
/// visibly presses in; the artwork keeps a small inset frame.
class Soft3DMobileMiniBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;

  const Soft3DMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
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
        color: p.raised,
        borderRadius: BorderRadius.circular(Soft3DTheme.radius),
        border: Border.all(color: p.separator),
        boxShadow: Soft3DTheme.raisedShadow(isDark, depth: 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => NowPlayingJourney.open(context,
            entry: NowPlayingEntry.miniPlayer),
          highlightColor: SoftContrast.mix(p.ink, p.panel, .05),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
                  child: Row(
                    children: [
                      _soft3dArt(track.displayImage, 42, isDark, 12),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MarqueeText(
                              track.title,
                              style: Soft3DTheme.titleStyle(
                                isDark: isDark,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Soft3DTheme.bodyStyle(
                                isDark: isDark,
                                fontSize: 12,
                                color: p.secondary,
                                height: 1.25,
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
                          size: 19,
                          color: isFav
                              ? Soft3DTheme.accentText(isDark, accent)
                              : p.secondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      SoftPressable(
                        style: Soft3DTheme.pressStyle(
                          isDark: isDark,
                          accent: accent,
                          cornerRadius: 21,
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
                                    width: 15,
                                    height: 15,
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

/// Wide Soft 3D player bar.
class Soft3DDesktopBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool isLyricsOpen;
  final VoidCallback? onLyricsTap;
  final VoidCallback? onCloseLyrics;

  const Soft3DDesktopBar({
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
    final p = Soft3DTheme.palette(isDark);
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(Soft3DTheme.radius),
        border: Border.all(color: p.separator),
        boxShadow: Soft3DTheme.raisedShadow(isDark, depth: 3),
      ),
      child: Row(
        children: [
          _soft3dArt(track.displayImage, 46, isDark, 12),
          const SizedBox(width: 12),
          SizedBox(
            width: 180,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeText(
                  track.title,
                  style: Soft3DTheme.titleStyle(
                    isDark: isDark,
                    fontSize: 14,
                  ),
                ),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Soft3DTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 12,
                    color: p.secondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: s.likedSongs,
            onPressed: () =>
                context.read<LocalLibraryService>().toggleFavourite(track),
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              size: 19,
              color: isFav
                  ? Soft3DTheme.accentText(isDark, accent)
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
                icon: Icon(Icons.shuffle_rounded, size: 18, color: p.secondary),
              ),
              IconButton(
                onPressed: player.previousTrack,
                tooltip: s.previousLabel,
                icon:
                    Icon(Icons.skip_previous_rounded, size: 25, color: p.ink),
              ),
              SoftPressable(
                style: Soft3DTheme.pressStyle(
                  isDark: isDark,
                  accent: accent,
                  cornerRadius: 20,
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
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: SoftContrast.on(accent),
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 23,
                            color: SoftContrast.on(accent),
                          ),
                  ),
                ),
              ),
              IconButton(
                onPressed: player.nextTrack,
                tooltip: s.nextLabel,
                icon: Icon(Icons.skip_next_rounded, size: 25, color: p.ink),
              ),
              IconButton(
                onPressed: player.toggleLoop,
                tooltip: s.repeatLabel,
                icon: Icon(Icons.repeat_rounded, size: 18, color: p.secondary),
              ),
            ],
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _Soft3DSeekBar(
              player: player,
              isDark: isDark,
              accent: accent,
              compact: true,
            ),
          ),
          IconButton(
            tooltip: s.queue,
            onPressed: () => runPlayerShortcut(context, ExtraControl.queue),
            icon: Icon(Icons.queue_music_rounded, size: 19, color: p.secondary),
          ),
          IconButton(
            tooltip: s.lyrics,
            isSelected: isLyricsOpen,
            onPressed: isLyricsOpen ? onCloseLyrics : onLyricsTap,
            icon: Icon(
              Icons.lyrics_outlined,
              size: 19,
              color: isLyricsOpen
                  ? Soft3DTheme.accentText(isDark, accent)
                  : p.secondary,
            ),
          ),
          TrackMenuButton(track: track),
        ],
      ),
    );
  }
}

/// Opens the Soft 3D Now Playing screen (Vinyl design).
void showSoft3DExpandedPlayer(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => PlayerSwipeDismissWrapper(
      onDismiss: () => Navigator.of(sheetCtx).pop(),
      child: const _Soft3DExpandedPlayer(),
    ),
  );
}

class _Soft3DExpandedPlayer extends StatelessWidget {
  const _Soft3DExpandedPlayer();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final accent = Theme.of(context).colorScheme.primary;
    final p = Soft3DTheme.palette(isDark);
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
    final animateDisc = !settings.reduceMotion && !SoftMotion.reduce(context);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            final discSize = landscape
                ? (constraints.maxHeight - 60).clamp(150.0, 330.0)
                : math.max(
                    150.0,
                    math.min(
                      constraints.maxWidth - 110,
                      math.min(340.0, constraints.maxHeight * .40),
                    ),
                  );

            final disc = ArtworkSwipeDeck(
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
                width: discSize,
                height: discSize,
                child: AnimatedArtworkScope(
                  track: track,
                  enabled: settings.animatedCoverArt,
                  isPlaying: snap.isPlaying,
                  builder: (context, videoCtrl) => _SoftVinyl(
                    size: discSize,
                    isDark: isDark,
                    isPlaying: snap.isPlaying,
                    animate: animateDisc,
                    artwork: Stack(
                      fit: StackFit.expand,
                      children: [
                        _soft3dArt(track.displayImage, discSize, isDark, 8),
                        AnimatedArtworkSurface(
                          controller: videoCtrl,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            final controls = Column(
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
                        style: Soft3DTheme.displayStyle(
                          isDark: isDark,
                          fontSize: 21,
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
                            ? Soft3DTheme.accentText(isDark, accent)
                            : p.secondary,
                      ),
                    ),
                  ],
                ),
                ClickableArtistText(
                  track.artist,
                  style: Soft3DTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 14,
                    color: p.secondary,
                  ),
                ),
                const SizedBox(height: 16),
                _Soft3DSeekBar(
                  player: player,
                  isDark: isDark,
                  accent: accent,
                ),
                const SizedBox(height: 16),
                _SoftDeck(
                  isDark: isDark,
                  child: TransportRow(
                    order: settings.transportOrder,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: player.toggleShuffle,
                tooltip: s.shuffleLabel,
                        icon: Icon(
                          Icons.shuffle_rounded,
                          size: 21,
                          color: snap.shuffle
                              ? Soft3DTheme.accentText(isDark, accent)
                              : p.secondary,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: player.previousTrack,
                tooltip: s.previousLabel,
                        icon: Icon(Icons.skip_previous_rounded,
                            size: 33, color: p.ink),
                      ),
                      SoftPressable(
                        style: Soft3DTheme.pressStyle(
                          isDark: isDark,
                          accent: accent,
                          cornerRadius: 33,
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
                                    width: 23,
                                    height: 23,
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
                            size: 33, color: p.ink),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: player.toggleLoop,
                tooltip: s.repeatLabel,
                        icon: Icon(
                          snap.loop == LoopMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          size: 21,
                          color: snap.loop != LoopMode.off
                              ? Soft3DTheme.accentText(isDark, accent)
                              : p.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Center(child: LivePlayerShortcuts(color: p.secondary)),
              ],
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: p.ink, size: 27),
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
                              size: 19, color: p.secondary),
                        ),
                      TrackMenuButton(track: track),
                    ],
                  ),
                  Expanded(
                    child: landscape
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              disc,
                              const SizedBox(width: 26),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(child: controls),
                                ),
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                disc,
                                const SizedBox(height: 22),
                                controls,
                                const SizedBox(height: 14),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A pressed-in deck: the transport sits in a sunken well so the raised play
/// disc reads as the one thing you can push.
class _SoftDeck extends StatelessWidget {
  final bool isDark;
  final Widget child;

  const _SoftDeck({required this.isDark, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(Soft3DTheme.radius + 8),
        border: Border.all(color: p.separator),
      ),
      child: child,
    );
  }
}

/// Vinyl presentation of the artwork: grooves, a label, and a tonearm that
/// lifts when playback stops. Reduce Motion keeps the disc still.
class _SoftVinyl extends StatefulWidget {
  final double size;
  final bool isDark;
  final bool isPlaying;
  final bool animate;
  final Widget artwork;

  const _SoftVinyl({
    required this.size,
    required this.isDark,
    required this.isPlaying,
    required this.animate,
    required this.artwork,
  });

  @override
  State<_SoftVinyl> createState() => _SoftVinylState();
}

class _SoftVinylState extends State<_SoftVinyl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_SoftVinyl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying ||
        oldWidget.animate != widget.animate) {
      _sync();
    }
  }

  void _sync() {
    if (widget.isPlaying && widget.animate) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(widget.isDark);
    final labelSize = widget.size * .40;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.raised,
            border: Border.all(color: p.separator),
            boxShadow: Soft3DTheme.raisedShadow(widget.isDark, depth: 6),
          ),
          child: RotationTransition(
            turns: _spin,
            child: CustomPaint(
              painter: _GroovePainter(
                color: p.ink.withValues(alpha: widget.isDark ? .16 : .10),
                labelFraction: labelSize / widget.size,
              ),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(labelSize / 2),
                  child: SizedBox(
                    width: labelSize,
                    height: labelSize,
                    child: widget.artwork,
                  ),
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.topEnd,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              top: widget.size * .04,
              end: widget.size * .04,
            ),
            child: AnimatedRotation(
              turns: widget.isPlaying && widget.animate ? .035 : 0,
              alignment: Alignment.topCenter,
              duration: SoftMotion.of(context, SoftMotion.slide),
              curve: SoftMotion.settle,
              child: Container(
                width: widget.size * .028,
                height: widget.size * .30,
                decoration: BoxDecoration(
                  color: p.control,
                  borderRadius: BorderRadius.circular(widget.size * .014),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GroovePainter extends CustomPainter {
  const _GroovePainter({required this.color, required this.labelFraction});

  final Color color;
  final double labelFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    for (var i = 0; i < 7; i++) {
      final r = radius * (labelFraction + .04 + i * .055);
      if (r >= radius) break;
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(_GroovePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.labelFraction != labelFraction;
}

class _Soft3DSeekBar extends StatefulWidget {
  final AudioPlayerService player;
  final bool isDark;
  final Color accent;
  final bool compact;

  const _Soft3DSeekBar({
    required this.player,
    required this.isDark,
    required this.accent,
    this.compact = false,
  });

  @override
  State<_Soft3DSeekBar> createState() => _Soft3DSeekBarState();
}

class _Soft3DSeekBarState extends State<_Soft3DSeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(widget.isDark);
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
                trackHeight: widget.compact ? 6 : 8,
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: widget.compact ? 7 : 9,
                  elevation: widget.compact ? 2 : 4,
                  pressedElevation: 1,
                ),
                overlayShape: RoundSliderOverlayShape(
                  overlayRadius: widget.compact ? 12 : 18,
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
                    style: Soft3DTheme.bodyStyle(
                      isDark: widget.isDark,
                      fontSize: 11,
                      color: p.secondary,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    _fmtRemaining(pos, widget.player.duration),
                    style: Soft3DTheme.bodyStyle(
                      isDark: widget.isDark,
                      fontSize: 11,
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
