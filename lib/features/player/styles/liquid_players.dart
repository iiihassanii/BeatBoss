import '../widgets/transport_row.dart';
import '../widgets/live_player_shortcuts.dart';
import '../../../core/models/player_controls.dart';
import '../widgets/player_shortcuts.dart';
import '../widgets/mini_strip.dart';
import '../../../core/models/mini_player_design.dart';
import '../widgets/focus_panel.dart';
import '../widgets/player_sleeve.dart';
import 'dart:math' as math;
import 'dart:ui';

import '../../shared/beatboss_motion.dart';
import '../now_playing_story.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../shared/universal_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/addon_models.dart';
import '../../../core/models/models.dart';
import '../../../core/models/player_design.dart';
import '../../../core/services/addon_service.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/desktop_tray_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/services/web_pip.dart';
import '../../../core/theme/liquid_theme.dart';
import '../../../core/utils/platform_helper.dart';
import '../../lyrics/lyrics_screen.dart';
import '../../queue/queue_list.dart';
import '../../queue/queue_screen.dart';
import '../../queue/queue_widgets.dart';
import '../../shared/artist_navigation.dart';
import '../../shared/marquee_text.dart';
import '../../shared/track_menu.dart';
import '../animated_artwork.dart';
import '../widgets/private_video_backdrop.dart';
import '../artwork_theme.dart';
import '../audio_stats_dialog.dart';
import '../desktop_fullscreen_player.dart';
import '../widgets/artwork_swipe_deck.dart';
import '../widgets/now_playing_cover_reveal.dart';
import '../widgets/mini_player_vinyl.dart';
import '../widgets/now_playing_vinyl.dart';
import '../widgets/reflect_appearance.dart';
import '../../../core/utils/beatboss_haptics.dart';
import '../widgets/actual_shader_backdrop.dart';
import '../widgets/audio_bend.dart';
import '../widgets/particle_orb_visualizer.dart';
import '../now_playing_actions.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../visualizer_screen.dart';
import '../../settings/settings_screen.dart' show HrirSettingsPage;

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

Widget _liquidArt(String url, double size, double radius, bool isDark) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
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
              errorWidget: (_, __, ___) => _liquidFallback(size, isDark),
            ),
          )
        : _liquidFallback(size, isDark),
  );
}

Widget _liquidFallback(double size, bool isDark) {
  return Container(
    width: size,
    height: size,
    color: isDark ? const Color(0xFF1F2433) : const Color(0xFFE4E8F0),
    child: Icon(
      CupertinoIcons.music_note_2,
      size: size * 0.44,
      color: isDark ? Colors.white38 : Colors.black38,
    ),
  );
}

Widget _liquidArtworkBackdrop({
  required String imageUrl,
  required Color glowColor,
  required bool isDark,
  required Widget child,
  Widget? shaderBackdrop,
  Widget? videoBackdrop,
  Widget? foregroundScrim,
  PlayerDesign design = PlayerDesign.current,
  Color? vinylTint,
}) {
  if (design == PlayerDesign.reflect) {
    return Stack(fit: StackFit.expand, children: [
      ReflectArtworkBackdrop(imageUrl: imageUrl, dark: isDark),
      if (videoBackdrop != null) Positioned.fill(child: videoBackdrop),
      child,
    ]);
  }
  final vinyl = design == PlayerDesign.vinyl;
  final useBlur =
      kIsWeb || (!PlatformHelper.isWindows && !PlatformHelper.isLinux);
  return Stack(
    children: [
      Positioned.fill(
        child: vinyl
            ? DecoratedBox(
                decoration:
                    BoxDecoration(gradient: vinylBackdrop(isDark, vinylTint)))
            : ColoredBox(color: LiquidGlassTheme.scaffoldBackground(isDark)),
      ),
      if (!vinyl &&
          design == PlayerDesign.current &&
          useBlur &&
          imageUrl.isNotEmpty)
        Positioned.fill(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: 56,
              sigmaY: 56,
            ),
            child: Opacity(
              opacity: isDark ? .50 : .30,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                memCacheWidth: 160,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      if (!vinyl)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: playerSurfaceGradient(isDark, glowColor),
            ),
          ),
        ),
      if (shaderBackdrop != null) Positioned.fill(child: shaderBackdrop),
      // The clip remains transparent until a valid local video is ready.
      // Keep it over the shader, but under the artwork and all player chrome.
      if (videoBackdrop != null) Positioned.fill(child: videoBackdrop),
      if (foregroundScrim != null) Positioned.fill(child: foregroundScrim),
      child,
    ],
  );
}

// ============================================================================
// MOBILE FLOATING GLASS MINI BAR
// ============================================================================

class LiquidMobileMiniBar extends StatefulWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool compact;

  const LiquidMobileMiniBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
    this.compact = false,
  });

  @override
  State<LiquidMobileMiniBar> createState() => _LiquidMobileMiniBarState();
}

class _LiquidMobileMiniBarState extends State<LiquidMobileMiniBar> {
  final _coverKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    final player = widget.player;
    final isDark = widget.isDark;
    final spinVinyl = context.select<SettingsService, bool>(
      (s) => s.miniPlayerVinyl,
    );
    final mini = context.select<SettingsService, MiniPlayerDesign?>((s) => s.miniDesign);
    if (mini != null) {
      return LiveMiniStrip(
        design: mini, track: track, player: player, narrow: widget.compact,
        vinyl: spinVinyl, open: () => showLiquidExpandedPlayer(context),
      );
    }
    final fg = isDark ? Colors.white : Colors.black;
    final muted = isDark ? Colors.white60 : Colors.black54;
    final accent = Theme.of(context).colorScheme.primary;
    final snap = context
        .select<AudioPlayerService, ({bool isPlaying, bool isBuffering})>(
      (p) => (isPlaying: p.isPlaying, isBuffering: p.isBuffering),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showLiquidExpandedPlayer(context,
          origin: NowPlayingCoverOrigin.capture(_coverKey.currentContext, track.id, 20)),
      child: GlassContainer(
        shape: const LiquidRoundedSuperellipse(borderRadius: 29),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 5),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  KeyedSubtree(
                    key: _coverKey,
                    child: spinVinyl
                        ? MiniPlayerVinyl(
                            key: ValueKey(track.id),
                            size: 40,
                            playing: snap.isPlaying && !snap.isBuffering,
                            label: _liquidArt(track.displayImage, 21.6, 10.8, isDark),
                          )
                        : _liquidArt(track.displayImage, 40, 20, isDark),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MarqueeText(
                          track.title,
                          style: TextStyle(
                            color: fg,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  MotionPress(child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: player.togglePlayPause,
                    icon: snap.isBuffering
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: fg),
                          )
                        : Icon(
                            snap.isPlaying
                                ? CupertinoIcons.pause_fill
                                : CupertinoIcons.play_fill,
                            color: fg,
                            size: 22,
                          ),
                  )),
                  if (!widget.compact)
                    MotionPress(child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: player.nextTrack,
                      icon: Icon(CupertinoIcons.forward_fill,
                          color: fg, size: 19),
                    )),
                ],
              ),
            ),
            ValueListenableBuilder<Duration>(
              valueListenable: player.positionNotifier,
              builder: (_, pos, __) {
                final totalMs = player.duration.inMilliseconds;
                final frac = totalMs > 0
                    ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0)
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: frac,
                      minHeight: 2.5,
                      backgroundColor: fg.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// DESKTOP FLOATING GLASS PLAYER BAR
// ============================================================================

class LiquidDesktopBar extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final bool isDark;
  final bool isLyricsOpen;
  final VoidCallback onLyricsTap;
  final VoidCallback onCloseLyrics;

  const LiquidDesktopBar({
    super.key,
    required this.track,
    required this.player,
    required this.isDark,
    required this.isLyricsOpen,
    required this.onLyricsTap,
    required this.onCloseLyrics,
  });

  void _openFullscreen(BuildContext context) {
    onCloseLyrics();
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const DesktopFullscreenPlayer()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fg = isDark ? Colors.white : Colors.black;
    final muted = isDark ? Colors.white60 : Colors.black54;
    final accent = Theme.of(context).colorScheme.primary;
    final state = context.select<
        AudioPlayerService,
        ({
          bool isPlaying,
          bool isBuffering,
          bool shuffle,
          LoopMode loop,
          double volume,
          Duration duration,
        })>(
      (p) => (
        isPlaying: p.isPlaying,
        isBuffering: p.isBuffering,
        shuffle: p.shuffleEnabled,
        loop: p.loopMode,
        volume: p.volume,
        duration: p.duration,
      ),
    );
    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: GlassContainer(
                  quality: GlassQuality.minimal,
                  useOwnLayer: true,
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
          RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        // Left: Artwork + Title/Artist + Fav
                        Expanded(
                          flex: 3,
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => _openFullscreen(context),
                                  child: Row(
                                    children: [
                                      _liquidArt(track.displayImage, 44,
                                          LiquidGlassTheme.radiusSmall, isDark),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            MarqueeText(
                                              track.title,
                                              style: TextStyle(
                                                color: fg,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              track.artist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  color: muted, fontSize: 11.5),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => context
                                    .read<LocalLibraryService>()
                                    .toggleFavourite(track),
                                icon: Icon(
                                  isFav
                                      ? CupertinoIcons.heart_fill
                                      : CupertinoIcons.heart,
                                  size: 18,
                                  color: isFav ? accent : muted,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Center: Glass Transport Pill
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.toggleShuffle,
                              icon: Icon(CupertinoIcons.shuffle,
                                  size: 17,
                                  color: state.shuffle ? accent : muted),
                            ),
                            MotionPress(child: IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.previousTrack,
                              icon: Icon(CupertinoIcons.backward_fill,
                                  size: 20, color: fg),
                            )),
                            const SizedBox(width: 4),
                            MotionPress(child: GlassButton.custom(
                              surfaceStyle: GlassSurfaceStyle.solid,
                              onTap: player.togglePlayPause,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: state.isBuffering
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: fg),
                                      )
                                    : Icon(
                                        state.isPlaying
                                            ? CupertinoIcons.pause_fill
                                            : CupertinoIcons.play_fill,
                                        color: fg,
                                        size: 20,
                                      ),
                              ),
                            )),
                            const SizedBox(width: 4),
                            MotionPress(child: IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.nextTrack,
                              icon: Icon(CupertinoIcons.forward_fill,
                                  size: 20, color: fg),
                            )),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: player.toggleLoop,
                              icon: Icon(
                                state.loop == LoopMode.one
                                    ? CupertinoIcons.repeat_1
                                    : CupertinoIcons.repeat,
                                size: 17,
                                color:
                                    state.loop != LoopMode.off ? accent : muted,
                              ),
                            ),
                          ],
                        ),

                        // Right: Quality Badge, Time, Lyrics, Queue, Volume, PiP, Expand
                        Expanded(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _LiquidQualityBadge(
                                    track: track, compact: true),
                                const SizedBox(width: 8),
                                ValueListenableBuilder<Duration>(
                                  valueListenable: player.positionNotifier,
                                  builder: (_, pos, __) => Text(
                                    '${_fmt(pos)} / ${_fmt(state.duration)}',
                                    style:
                                        TextStyle(color: muted, fontSize: 11.5),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: onLyricsTap,
                                  icon: Icon(Icons.lyrics_outlined,
                                      size: 18,
                                      color: isLyricsOpen ? accent : muted),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => QueueScreen.open(context),
                                  icon: Icon(Icons.queue_music,
                                      size: 19, color: muted),
                                ),
                                SizedBox(
                                  width: 82,
                                  child: Slider(
                                    value: state.volume.clamp(0.0, 1.0),
                                    onChanged: player.setVolume,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: kIsWeb
                                      ? 'Picture-in-Picture'
                                      : 'Miniplayer',
                                  onPressed: kIsWeb
                                      ? () => WebPipService.toggle(player)
                                      : () => context
                                          .read<DesktopTrayService>()
                                          .enterMiniPlayer(),
                                  icon: Icon(Icons.picture_in_picture_alt,
                                      size: 18, color: muted),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _openFullscreen(context),
                                  icon: Icon(Icons.open_in_full,
                                      size: 17, color: muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<Duration>(
                    valueListenable: player.positionNotifier,
                    builder: (_, pos, __) {
                      final totalMs = state.duration.inMilliseconds;
                      final frac = totalMs > 0
                          ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0)
                          : 0.0;
                      return LayoutBuilder(
                        builder: (context, c) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (d) {
                            if (totalMs <= 0) return;
                            final p = (d.localPosition.dx / c.maxWidth)
                                .clamp(0.0, 1.0);
                            player.seekTo(
                                Duration(milliseconds: (p * totalMs).round()));
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: frac,
                              minHeight: 3,
                              backgroundColor: fg.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                        ),
                      );
                    },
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

// ============================================================================
// MOBILE EXPANDED LIQUID PLAYER (Portrait + Landscape)
// ============================================================================

void showLiquidExpandedPlayer(BuildContext context, {NowPlayingCoverOrigin? origin}) {
  final outerPad = MediaQuery.viewPaddingOf(context);
  final player = context.read<AudioPlayerService>();
  final settings = context.read<SettingsService>();
  final track = player.currentTrack;
  final animates = origin != null && track?.id == origin.trackId &&
      !MediaQuery.disableAnimationsOf(context) && !MediaQuery.accessibleNavigationOf(context);
  final target = GlobalKey();
  BeatBossHaptics.tap(settings);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    useRootNavigator: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: animates ? AnimationStyle.noAnimation : null,
    builder: (sheetCtx) {
      final playerSheet = PlayerSwipeDismissWrapper(
        dragTopCornerRadius: LiquidGlassTheme.radiusLarge,
        onDismiss: () => Navigator.of(sheetCtx).pop(),
        child: _LiquidExpandedPlayerSheet(
          topInset: outerPad.top,
          bottomInset: outerPad.bottom,
          coverTarget: animates ? target : null,
        ),
      );
      if (!animates) return playerSheet;
      return NowPlayingCoverReveal(
        origin: origin,
        targetKey: target,
        poster: (_) => _liquidArt(track!.displayImage, 1024, 0, settings.isDarkMode),
        child: playerSheet,
      );
    },
  );
}

class _LiquidExpandedPlayerSheet extends StatelessWidget {
  final double topInset;
  final double bottomInset;
  final GlobalKey? coverTarget;

  const _LiquidExpandedPlayerSheet({
    required this.topInset,
    required this.bottomInset,
    this.coverTarget,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final size = MediaQuery.sizeOf(context);
    final portrait = size.width <= size.height;
    final design = portrait ? settings.playerDesign : PlayerDesign.current;
    final vinyl = design == PlayerDesign.vinyl;
    final reflect = design == PlayerDesign.reflect;
    final focus = design == PlayerDesign.visualizer || design == PlayerDesign.lyricsFocus;
    final sleeve = design == PlayerDesign.minimal || design == PlayerDesign.cassette;
    final isDark = settings.isDarkMode;
    final fg = vinyl
        ? (isDark ? const Color(0xfff4dbbb) : const Color(0xff44232b))
        : reflect
            ? reflectForeground(isDark)
            : (isDark ? Colors.white : Colors.black);
    final muted = vinyl
        ? (isDark ? const Color(0xffd2b8ac) : const Color(0xff6b4151))
        : reflect
            ? reflectMuted(isDark)
            : (isDark ? Colors.white60 : Colors.black54);
    final accent = vinyl
        ? (isDark ? const Color(0xfff3a7a7) : const Color(0xff923449))
        : reflect
            ? reflectAccent(isDark)
            : Theme.of(context).colorScheme.primary;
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

    return ArtworkTheme.withPalette(
      imageUrl: track.displayImage,
      enabled: !reflect &&
          (settings.useDynamicPlayerColors || settings.visualizerArtworkGradient),
      builder: (context, artScheme, artworkScheme) {
        final routePad = MediaQuery.viewPaddingOf(context);
        final effectiveTop = (topInset > 0 ? topInset : routePad.top) + 22.0;
        final effectiveBottom =
            (bottomInset > 0 ? bottomInset : routePad.bottom) + 14.0;
        final usePreset = !reflect && settings.visualizerArtworkGradient;
        final audioReactive = usePreset && settings.visualizerBackgroundBend;
        final visible = ModalRoute.isCurrentOf(context) ?? true;
        final tint = isDark ? Colors.black : Colors.white;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: _liquidArtworkBackdrop(
            design: design,
            imageUrl: track.displayImage,
            glowColor: artScheme.primary,
            vinylTint: artworkScheme?.primary,
            isDark: isDark,
            shaderBackdrop: usePreset
                ? AudioBendDriver(
                    source: player.pcmStream,
                    sourceKey: track.id,
                    active: !kIsWeb &&
                        audioReactive &&
                        visible &&
                        snap.isPlaying &&
                        !snap.isBuffering,
                    builder: (context, bend) => ActualShaderBackdrop(
                      scheme: artScheme,
                      imageUrl: track.displayImage,
                      style: VisualizerBackdropStyle.fromId(
                          settings.visualizerBackdropStyle),
                      strength: settings.visualizerColorStrength,
                      coverColors: settings.visualizerCoverPalette,
                      audioBend: audioReactive ? bend : null,
                    ),
                  )
                : null,
            videoBackdrop: PrivateVideoBackdrop(
              track: track,
              playing: snap.isPlaying,
              isDark: isDark,
            ),
            foregroundScrim: usePreset || vinyl
                ? IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: portrait
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  tint.withValues(alpha: isDark ? 0.38 : 0.60),
                                  tint.withValues(alpha: isDark ? 0.42 : 0.73),
                                ],
                                stops: const [0.49, 0.67, 1],
                              )
                            : LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  tint.withValues(alpha: isDark ? 0.51 : 0.73),
                                  tint.withValues(alpha: isDark ? 0.60 : 0.80),
                                ],
                                stops: const [0.30, 0.52, 1],
                              ),
                      ),
                    ),
                  )
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: portrait
                      ? EdgeInsets.zero
                      : EdgeInsets.fromLTRB(
                          20 + routePad.left,
                          effectiveTop.clamp(28.0, 108.0),
                          20 + routePad.right,
                          effectiveBottom.clamp(16.0, 96.0),
                        ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (!portrait) {
                        final artSize =
                            (constraints.maxHeight - 16).clamp(140.0, 300.0);
                        return Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                  LiquidGlassTheme.radiusLarge),
                              child: SizedBox(
                                key: coverTarget,
                                width: artSize,
                                height: artSize,
                                child: AnimatedArtworkScope(
                                  track: track,
                                  enabled: settings.animatedCoverArt,
                                  isPlaying: snap.isPlaying,
                                  builder: (context, videoCtrl) => Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _liquidArt(track.displayImage, artSize,
                                          LiquidGlassTheme.radiusLarge, isDark),
                                      AnimatedArtworkSurface(
                                        controller: videoCtrl,
                                        borderRadius: BorderRadius.circular(
                                            LiquidGlassTheme.radiusLarge),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Spacer(),
                                      if (!kIsWeb)
                                        IconButton(
                                          tooltip: 'Visualiser',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () =>
                                              Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const VisualizerScreen(),
                                            ),
                                          ),
                                          icon: Icon(Icons.graphic_eq_rounded,
                                              color: muted, size: 20),
                                        ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => Navigator.pop(context),
                                        icon: Icon(CupertinoIcons.chevron_down,
                                            color: muted),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: MarqueeText(
                                          track.title,
                                          style: TextStyle(
                                            color: fg,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => context
                                            .read<LocalLibraryService>()
                                            .toggleFavourite(track),
                                        icon: Icon(
                                          isFav
                                              ? CupertinoIcons.heart_fill
                                              : CupertinoIcons.heart,
                                          color: isFav ? accent : muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClickableArtistText(
                                          track.artist,
                                          style: TextStyle(
                                              color: muted, fontSize: 14),
                                        ),
                                      ),
                                      _LiquidPlayerMenuButton(
                                          track: track,
                                          player: player,
                                          color: muted),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  _LiquidSlider(
                                      player: player,
                                      duration: snap.duration,
                                      muted: muted),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconButton(
                                        onPressed: () => showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (_) => const LyricsScreen(),
                                        ),
                                        icon: Icon(Icons.lyrics_outlined,
                                            color: muted),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          MotionPress(
                                              child: IconButton(
                                            onPressed: player.previousTrack,
                                            icon: Icon(
                                                CupertinoIcons.backward_fill,
                                                size: 32,
                                                color: fg),
                                          )),
                                          const SizedBox(width: 14),
                                          MotionPress(
                                              child: GlassButton.custom(
                                            onTap: player.togglePlayPause,
                                            child: Padding(
                                              padding: const EdgeInsets.all(14),
                                              child: Icon(
                                                snap.isPlaying
                                                    ? CupertinoIcons.pause_fill
                                                    : CupertinoIcons.play_fill,
                                                color: fg,
                                                size: 32,
                                              ),
                                            ),
                                          )),
                                          const SizedBox(width: 14),
                                          MotionPress(
                                              child: IconButton(
                                            onPressed: player.nextTrack,
                                            icon: Icon(
                                                CupertinoIcons.forward_fill,
                                                size: 32,
                                                color: fg),
                                          )),
                                        ],
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            QueueScreen.open(context),
                                        icon: Icon(Icons.queue_music,
                                            color: muted),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      final width = constraints.maxWidth;
                      final headerTop =
                          (topInset > 0 ? topInset : routePad.top) + 5;
                      final controlsBottom = effectiveBottom.clamp(16.0, 96.0);
                      final timeLabelHeight =
                          MediaQuery.textScalerOf(context).scale(11.5) * 2;
                      // Let the artwork grow into the space above the controls.
                      // On short screens, reserve room for the artwork and the
                      // controls, and allow the sheet to scroll if necessary.
                      const minimumArtHeight = 230.0;
                      final fixedControlsHeight = reflect ? 330.0 : 310.0;
                      final minimumHeight = minimumArtHeight +
                          fixedControlsHeight +
                          timeLabelHeight +
                          controlsBottom;
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight < minimumHeight
                              ? minimumHeight
                              : constraints.maxHeight,
                          child: Column(
                            children: [
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Let the artwork fade behind the title area
                                    // without moving the slider or lower controls.
                                    if (design == PlayerDesign.current)
                                      Positioned.fill(
                                        bottom: -52,
                                        child: ArtworkSwipeDeck(
                                          lyricInsets: EdgeInsets.fromLTRB(14, headerTop + 52, 14, 66),
                                          swipe: settings.trackSwipe,
                                          onLongPress: settings.coverHold == null ? null : () {
                                            final action = settings.coverHold;
                                            if (action != null) runPlayerShortcut(context, action);
                                          },
                                          onDoubleTap: settings.doubleTapCover
                                              ? () => context.read<LocalLibraryService>().toggleFavourite(track,
                                                  addonService: context.read<AddonService>())
                                              : null,
                                          trackKey: track.id,
                                          onNext: player.nextTrack,
                                          onPrevious: player.previousTrack,
                                          child: ShaderMask(
                                            blendMode: BlendMode.dstIn,
                                            shaderCallback: (bounds) =>
                                                const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.white,
                                                Colors.white,
                                                Color(0xAFFFFFFF),
                                                Colors.transparent
                                              ],
                                              stops: [0, 0.76, 0.89, 1],
                                            ).createShader(bounds),
                                            child: AnimatedArtworkScope(
                                              key: coverTarget,
                                              track: track,
                                              enabled:
                                                  settings.animatedCoverArt,
                                              isPlaying: snap.isPlaying,
                                              builder: (context, videoCtrl) =>
                                                  Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  _liquidArt(track.displayImage,
                                                      width, 0, isDark),
                                                  AnimatedArtworkSurface(
                                                      controller: videoCtrl,
                                                      fit: BoxFit.cover),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (focus)
                                      Positioned.fill(
                                        top: headerTop + 52,
                                        bottom: 14,
                                        left: 22,
                                        right: 22,
                                        child: RepaintBoundary(
                                          key: coverTarget,
                                          child: Center(child: FocusPanel(
                                            design: design,
                                            dark: isDark,
                                            active: visible && snap.isPlaying && !snap.isBuffering,
                                            artwork: _liquidArt(track.displayImage, 260, 0, isDark),
                                          )),
                                        ),
                                      )
                                    else if (sleeve)
                                      Positioned.fill(
                                        top: headerTop + 52,
                                        bottom: 14,
                                        left: 22,
                                        right: 22,
                                        child: ArtworkSwipeDeck(
                                          lyricInsets: const EdgeInsets.all(10),
                                          swipe: settings.trackSwipe,
                                          onLongPress: settings.coverHold == null ? null : () {
                                            final action = settings.coverHold;
                                            if (action != null) runPlayerShortcut(context, action);
                                          },
                                          onDoubleTap: settings.doubleTapCover
                                              ? () => context.read<LocalLibraryService>().toggleFavourite(track,
                                                  addonService: context.read<AddonService>())
                                              : null,
                                          trackKey: track.id,
                                          onNext: player.nextTrack,
                                          onPrevious: player.previousTrack,
                                          child: RepaintBoundary(
                                            key: coverTarget,
                                            child: PlayerSleeve(
                                              design: design,
                                              dark: isDark,
                                              playing: visible && snap.isPlaying && !snap.isBuffering,
                                              artwork: _liquidArt(track.displayImage, 260, 0, isDark),
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (vinyl)
                                      Positioned.fill(
                                        top: headerTop + 52,
                                        bottom: 10,
                                        left: 17,
                                        right: 17,
                                        child: ArtworkSwipeDeck(
                                          lyricInsets: const EdgeInsets.all(10),
                                          swipe: settings.trackSwipe,
                                          onLongPress: settings.coverHold == null ? null : () {
                                            final action = settings.coverHold;
                                            if (action != null) runPlayerShortcut(context, action);
                                          },
                                          onDoubleTap: settings.doubleTapCover
                                              ? () => context.read<LocalLibraryService>().toggleFavourite(track,
                                                  addonService: context.read<AddonService>())
                                              : null,
                                          trackKey: track.id,
                                          onNext: player.nextTrack,
                                          onPrevious: player.previousTrack,
                                          child: Center(
                                            child: RepaintBoundary(
                                              key: coverTarget,
                                              child: NowPlayingVinyl(
                                                key: ValueKey(
                                                    'liquid-vinyl-${track.id}'),
                                                playing: visible &&
                                                    snap.isPlaying &&
                                                    !snap.isBuffering,
                                                artwork: _liquidArt(
                                                    track.displayImage,
                                                    118,
                                                    0,
                                                    isDark),
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      Positioned.fill(
                                        top: headerTop + 49,
                                        bottom: 15,
                                        left: reflect ? 64 : 29,
                                        right: reflect ? 64 : 29,
                                        child: LayoutBuilder(
                                          builder: (context, artBounds) {
                                            final artSize = math.min(
                                                artBounds.maxWidth,
                                                artBounds.maxHeight);
                                            final radius =
                                                reflect ? 27.0 : 14.0;
                                            return Center(
                                              child: SizedBox.square(
                                                key: coverTarget,
                                                dimension: artSize,
                                                child: DecoratedBox(
                                                  key: ValueKey(
                                                      'liquid-square-art-${design.id}'),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            radius),
                                                    boxShadow: reflect
                                                        ? const [BoxShadow(
                                                            color: Color(0x8a060b19),
                                                            spreadRadius: 6,
                                                            blurRadius: 34,
                                                            offset: Offset(0, 16))]
                                                        : const [BoxShadow(
                                                            color: Colors.black38,
                                                            blurRadius: 22,
                                                            offset: Offset(0, 10))],
                                                  ),
                                                  child: ArtworkSwipeDeck(
                                                    lyricInsets: const EdgeInsets.all(10),
                                                    swipe: settings.trackSwipe,
                                                    onLongPress: settings.coverHold == null ? null : () {
                                                      final action = settings.coverHold;
                                                      if (action != null) runPlayerShortcut(context, action);
                                                    },
                                                    onDoubleTap: settings.doubleTapCover
                                                        ? () => context.read<LocalLibraryService>().toggleFavourite(track,
                                                            addonService: context.read<AddonService>())
                                                        : null,
                                                    trackKey: track.id,
                                                    onNext: player.nextTrack,
                                                    onPrevious:
                                                        player.previousTrack,
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              radius),
                                                      child:
                                                          AnimatedArtworkScope(
                                                        track: track,
                                                        enabled: settings
                                                            .animatedCoverArt,
                                                        isPlaying:
                                                            snap.isPlaying,
                                                        builder: (context,
                                                                videoCtrl) =>
                                                            Stack(
                                                          fit: StackFit.expand,
                                                          children: [
                                                            _liquidArt(
                                                                track
                                                                    .displayImage,
                                                                artSize,
                                                                radius,
                                                                isDark),
                                                            AnimatedArtworkSurface(
                                                                controller:
                                                                    videoCtrl,
                                                                fit: BoxFit
                                                                    .cover),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    if (!vinyl && !reflect && !sleeve && !focus)
                                      const Positioned(
                                        left: 0,
                                        right: 0,
                                        top: 0,
                                        height: 120,
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Color(0x99000000),
                                                  Colors.transparent
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned(
                                      left: 12,
                                      right: 12,
                                      top: headerTop,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Semantics(
                                            button: true,
                                            label: 'Close Now Playing',
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () =>
                                                  Navigator.pop(context),
                                              child: SizedBox(
                                                width: 72,
                                                height: 48,
                                                child: Center(
                                                  child: Container(
                                                    width: 38,
                                                    height: 4,
                                                    decoration: BoxDecoration(
                                                        color: vinyl || reflect || sleeve || focus
                                                            ? muted
                                                            : Colors.white70,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(2)),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (!kIsWeb)
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: IconButton(
                                                tooltip: 'Visualiser',
                                                onPressed: () =>
                                                    Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                      builder: (_) =>
                                                          const VisualizerScreen()),
                                                ),
                                                icon: Icon(
                                                    Icons.graphic_eq_rounded,
                                                    color: vinyl || reflect || sleeve || focus
                                                        ? fg
                                                        : Colors.white),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                    20, 2, 20, controlsBottom),
                                child: Builder(builder: (context) {
                                  final controls = Column(children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: MarqueeText(
                                            track.title,
                                            style: TextStyle(
                                              color: fg,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: IconButton(
                                            padding: EdgeInsets.zero,
                                            onPressed: () => context
                                                .read<LocalLibraryService>()
                                                .toggleFavourite(track),
                                            icon: Icon(
                                              isFav
                                                  ? CupertinoIcons.heart_fill
                                                  : CupertinoIcons.heart,
                                              color: isFav ? accent : muted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClickableArtistText(
                                            track.artist,
                                            style: TextStyle(
                                                color: muted, fontSize: 15),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: Center(
                                            child: _LiquidPlayerMenuButton(
                                                track: track,
                                                player: player,
                                                color: muted),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        activeTrackColor: vinyl || reflect ? accent : null,
                                        thumbColor: vinyl || reflect ? accent : null,
                                      ),
                                      child: _LiquidSlider(
                                          player: player,
                                          duration: snap.duration,
                                          muted: muted),
                                    ),
                                    const SizedBox(height: 18),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: TransportRow(order: settings.transportOrder,
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Selector<AudioPlayerService, bool>(
                                            selector: (_, p) =>
                                                p.shuffleEnabled,
                                            builder: (_, shuffle, __) =>
                                                IconButton(
                                              onPressed: player.toggleShuffle,
                                              icon: Icon(
                                                CupertinoIcons.shuffle,
                                                size: 20,
                                                color: shuffle ? accent : muted,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: width < 360 ? 0 : 7),
                                          MotionPress(
                                              child: IconButton(
                                            onPressed: player.previousTrack,
                                            icon: Icon(
                                                CupertinoIcons.backward_fill,
                                                size: 36,
                                                color: fg),
                                          )),
                                          SizedBox(width: width < 360 ? 0 : 14),
                                          MotionPress(
                                              child: GlassButton.custom(
                                            onTap: player.togglePlayPause,
                                            child: Padding(
                                              padding: const EdgeInsets.all(18),
                                              child: snap.isBuffering
                                                  ? SizedBox(
                                                      width: 30,
                                                      height: 30,
                                                      child:
                                                          CircularProgressIndicator(
                                                              strokeWidth: 2.5,
                                                              color: fg),
                                                    )
                                                  : Icon(
                                                      snap.isPlaying
                                                          ? CupertinoIcons
                                                              .pause_fill
                                                          : CupertinoIcons
                                                              .play_fill,
                                                      color: reflect ? accent : fg,
                                                      size: 38,
                                                    ),
                                            ),
                                          )),
                                          SizedBox(width: width < 360 ? 0 : 14),
                                          MotionPress(
                                              child: IconButton(
                                            onPressed: player.nextTrack,
                                            icon: Icon(
                                                CupertinoIcons.forward_fill,
                                                size: 36,
                                                color: fg),
                                          )),
                                          SizedBox(width: width < 360 ? 0 : 7),
                                          Selector<AudioPlayerService,
                                              LoopMode>(
                                            selector: (_, p) => p.loopMode,
                                            builder: (_, loop, __) =>
                                                IconButton(
                                              onPressed: player.toggleLoop,
                                              icon: Icon(
                                                loop == LoopMode.one
                                                    ? CupertinoIcons.repeat_1
                                                    : CupertinoIcons.repeat,
                                                size: 20,
                                                color: loop != LoopMode.off
                                                    ? accent
                                                    : muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    PlayerShortcuts(
                                      items: settings.extraControls,
                                      color: muted,
                                      onAction: (action) {
                                        switch (action) {
                                          case ExtraControl.lyrics:
                                            showModalBottomSheet(
                                              context: context,
                                              isScrollControlled: true,
                                              backgroundColor: Colors.transparent,
                                              builder: (_) => const LyricsScreen(),
                                            );
                                            break;
                                          case ExtraControl.queue:
                                            QueueScreen.open(context);
                                            break;
                                          case ExtraControl.timer:
                                            showSleepTimerSheet(context);
                                            break;
                                          case ExtraControl.stats:
                                            showAudioStatsDialog(context);
                                            break;
                                        }
                                      },
                                    ),
                                  ]);
                                  return reflect
                                      ? ReflectControlsPanel(
                                          key: const ValueKey('reflect-controls'),
                                          dark: isDark,
                                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                                          child: controls)
                                      : controls;
                                }),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// DESKTOP FULLSCREEN LIQUID PLAYER
// ============================================================================

class LiquidDesktopFullscreenPlayer extends StatefulWidget {
  const LiquidDesktopFullscreenPlayer({super.key});

  @override
  State<LiquidDesktopFullscreenPlayer> createState() =>
      _LiquidDesktopFullscreenPlayerState();
}

class _LiquidDesktopFullscreenPlayerState
    extends State<LiquidDesktopFullscreenPlayer> {
  String? _sidePane;
  double _paneWidth = 380.0;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    final fg = isDark ? Colors.white : Colors.black;
    final muted = isDark ? Colors.white60 : Colors.black54;
    final accent = Theme.of(context).colorScheme.primary;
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
    if (track == null) {
      return Scaffold(
        backgroundColor: LiquidGlassTheme.scaffoldBackground(isDark),
        body: Center(
          child: GlassButton.custom(
            shape: const LiquidRoundedSuperellipse(borderRadius: 19),
            onTap: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text('Back'),
            ),
          ),
        ),
      );
    }

    final isFav = context.select<LocalLibraryService, bool>(
      (lib) => lib.isFavourite(track.id),
    );

    return ArtworkTheme(
      imageUrl: track.displayImage,
      enabled: settings.useDynamicPlayerColors,
      builder: (context, artScheme) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: _liquidArtworkBackdrop(
            imageUrl: track.displayImage,
            glowColor: artScheme.primary,
            isDark: isDark,
            child: SafeArea(
              top: false,
              child: Padding(
                padding:
                    EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      Navigator.of(context, rootNavigator: true)
                                          .pop(),
                                  icon: Icon(CupertinoIcons.chevron_down,
                                      color: muted),
                                ),
                                const Spacer(),
                                if (!kIsWeb)
                                  IconButton(
                                    tooltip: 'Visualiser',
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const VisualizerScreen()),
                                    ),
                                    icon: Icon(Icons.graphic_eq_rounded,
                                        color: muted, size: 21),
                                  ),
                                _LiquidPlayerMenuButton(
                                    track: track, player: player, color: muted),
                              ],
                            ),
                          ),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final isCompact = _sidePane != null;
                                final artSize = isCompact
                                    ? (constraints.maxHeight * 0.46)
                                        .clamp(160.0, 320.0)
                                    : (constraints.maxHeight * 0.68)
                                        .clamp(180.0, 420.0);

                                final artWidget = ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                      LiquidGlassTheme.radiusLarge),
                                  child: SizedBox(
                                    width: artSize,
                                    height: artSize,
                                    child: AnimatedArtworkScope(
                                      track: track,
                                      enabled: settings.animatedCoverArt,
                                      isPlaying: snap.isPlaying,
                                      builder: (context, videoCtrl) => Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          _liquidArt(
                                              track.displayImage,
                                              artSize,
                                              LiquidGlassTheme.radiusLarge,
                                              isDark),
                                          AnimatedArtworkSurface(
                                            controller: videoCtrl,
                                            borderRadius: BorderRadius.circular(
                                                LiquidGlassTheme.radiusLarge),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );

                                final controlsBlock = ConstrainedBox(
                                  constraints: BoxConstraints(
                                      maxWidth: isCompact ? 460 : 500),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: MarqueeText(
                                              track.title,
                                              style: TextStyle(
                                                color: fg,
                                                fontSize: isCompact ? 22 : 30,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => context
                                                .read<LocalLibraryService>()
                                                .toggleFavourite(track),
                                            icon: Icon(
                                              isFav
                                                  ? CupertinoIcons.heart_fill
                                                  : CupertinoIcons.heart,
                                              color: isFav ? accent : muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      ClickableArtistText(
                                        track.artist,
                                        style: TextStyle(
                                            color: muted,
                                            fontSize: isCompact ? 13 : 15),
                                      ),
                                      const SizedBox(height: 18),
                                      _LiquidSlider(
                                          player: player,
                                          duration: snap.duration,
                                          muted: muted),
                                      const SizedBox(height: 20),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Selector<AudioPlayerService, bool>(
                                            selector: (_, p) =>
                                                p.shuffleEnabled,
                                            builder: (_, shuffle, __) =>
                                                IconButton(
                                              tooltip: 'Shuffle',
                                              onPressed: player.toggleShuffle,
                                              icon: Icon(
                                                CupertinoIcons.shuffle,
                                                size: isCompact ? 18 : 20,
                                                color: shuffle ? accent : muted,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          MotionPress(child: IconButton(
                                            onPressed: player.previousTrack,
                                            icon: Icon(
                                                CupertinoIcons.backward_fill,
                                                size: isCompact ? 30 : 36,
                                                color: fg),
                                          )),
                                          const SizedBox(width: 18),
                                          MotionPress(child: GlassButton.custom(
                                            onTap: player.togglePlayPause,
                                            child: Padding(
                                              padding: EdgeInsets.all(
                                                  isCompact ? 14 : 18),
                                              child: snap.isBuffering
                                                  ? SizedBox(
                                                      width: 28,
                                                      height: 28,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.5,
                                                        color: fg,
                                                      ),
                                                    )
                                                  : Icon(
                                                      snap.isPlaying
                                                          ? CupertinoIcons
                                                              .pause_fill
                                                          : CupertinoIcons
                                                              .play_fill,
                                                      size: isCompact ? 32 : 38,
                                                      color: fg,
                                                    ),
                                            ),
                                          )),
                                          const SizedBox(width: 18),
                                          MotionPress(child: IconButton(
                                            onPressed: player.nextTrack,
                                            icon: Icon(
                                                CupertinoIcons.forward_fill,
                                                size: isCompact ? 30 : 36,
                                                color: fg),
                                          )),
                                          const SizedBox(width: 8),
                                          Selector<AudioPlayerService,
                                              LoopMode>(
                                            selector: (_, p) => p.loopMode,
                                            builder: (_, loop, __) =>
                                                IconButton(
                                              tooltip: 'Repeat',
                                              onPressed: player.toggleLoop,
                                              icon: Icon(
                                                loop == LoopMode.one
                                                    ? CupertinoIcons.repeat_1
                                                    : CupertinoIcons.repeat,
                                                size: isCompact ? 18 : 20,
                                                color: loop != LoopMode.off
                                                    ? accent
                                                    : muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          IconButton(
                                            tooltip: 'Lyrics',
                                            onPressed: () => setState(() {
                                              _sidePane = _sidePane == 'lyrics'
                                                  ? null
                                                  : 'lyrics';
                                            }),
                                            icon: Icon(Icons.lyrics_outlined,
                                                size: 20,
                                                color: _sidePane == 'lyrics'
                                                    ? accent
                                                    : muted),
                                          ),
                                          const SizedBox(width: 24),
                                          IconButton(
                                            tooltip: kIsWeb
                                                ? 'Picture-in-Picture'
                                                : 'Miniplayer',
                                            onPressed: kIsWeb
                                                ? () =>
                                                    WebPipService.toggle(player)
                                                : () => context
                                                    .read<DesktopTrayService>()
                                                    .enterMiniPlayer(),
                                            icon: Icon(
                                                Icons.picture_in_picture_alt,
                                                size: 20,
                                                color: muted),
                                          ),
                                          const SizedBox(width: 24),
                                          IconButton(
                                            tooltip: 'Queue',
                                            onPressed: () => setState(() {
                                              _sidePane = _sidePane == 'queue'
                                                  ? null
                                                  : 'queue';
                                            }),
                                            icon: Icon(Icons.queue_music,
                                                size: 21,
                                                color: _sidePane == 'queue'
                                                    ? accent
                                                    : muted),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );

                                if (isCompact) {
                                  return Center(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 12),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          artWidget,
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 8,
                                            alignment: WrapAlignment.center,
                                            children: [
                                              _LiquidQualityBadge(track: track),
                                              _LiquidAddonBadge(track: track),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          controlsBlock,
                                        ],
                                      ),
                                    ),
                                  );
                                }

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 36, vertical: 16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          artWidget,
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 8,
                                            alignment: WrapAlignment.center,
                                            children: [
                                              _LiquidQualityBadge(track: track),
                                              _LiquidAddonBadge(track: track),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 44),
                                      Expanded(child: controlsBlock),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_sidePane != null) ...[
                      MouseRegion(
                        cursor: SystemMouseCursors.resizeColumn,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragUpdate: (d) {
                            final maxW =
                                (MediaQuery.sizeOf(context).width * 0.55)
                                    .clamp(280.0, 720.0);
                            setState(() {
                              _paneWidth =
                                  (_paneWidth - d.delta.dx).clamp(260.0, maxW);
                            });
                          },
                          child: Container(
                            width: 6,
                            alignment: Alignment.center,
                            child: Container(
                              width: 1,
                              color: LiquidGlassTheme.hairlineBorder(isDark),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: _paneWidth,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                          child: GlassContainer.card(
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  child: Row(
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            setState(() => _sidePane = 'queue'),
                                        child: Text(
                                          'Queue',
                                          style: TextStyle(
                                            color: _sidePane == 'queue'
                                                ? accent
                                                : muted,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => setState(
                                            () => _sidePane = 'lyrics'),
                                        child: Text(
                                          'Lyrics',
                                          style: TextStyle(
                                            color: _sidePane == 'lyrics'
                                                ? accent
                                                : muted,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (_sidePane == 'queue')
                                        TextButton(
                                          onPressed:
                                              player.clearQueueKeepCurrent,
                                          child: Text('Clear',
                                              style: TextStyle(color: accent)),
                                        ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            setState(() => _sidePane = null),
                                        icon: Icon(CupertinoIcons.xmark,
                                            size: 16, color: muted),
                                      ),
                                    ],
                                  ),
                                ),
                                Divider(
                                    height: 1,
                                    color: LiquidGlassTheme.hairlineBorder(
                                        isDark)),
                                Expanded(
                                  child: _sidePane == 'queue'
                                      ? Column(
                                          children: [
                                            const Expanded(child: QueueList()),
                                            Divider(
                                              height: 1,
                                              color: LiquidGlassTheme
                                                  .hairlineBorder(isDark),
                                            ),
                                            const Padding(
                                              padding: EdgeInsets.fromLTRB(
                                                  14, 6, 10, 6),
                                              child: QueueControls(),
                                            ),
                                          ],
                                        )
                                      : LyricsList(
                                          isDark: isDark,
                                          showHeader: false,
                                          onClose: () =>
                                              setState(() => _sidePane = null),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiquidSlider extends StatelessWidget {
  final AudioPlayerService player;
  final Duration duration;
  final Color muted;

  const _LiquidSlider({
    required this.player,
    required this.duration,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: player.positionNotifier,
      builder: (_, pos, __) {
        final totalMs = duration.inMilliseconds;
        final val =
            totalMs > 0 ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
        return Column(
          children: [
            Slider(
              value: val,
              onChanged: (v) {
                if (totalMs > 0) {
                  player.seekTo(Duration(milliseconds: (v * totalMs).round()));
                }
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_fmt(pos), style: TextStyle(color: muted, fontSize: 11.5)),
                Text(_fmtRemaining(pos, duration),
                    style: TextStyle(color: muted, fontSize: 11.5)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _LiquidQualityBadge extends StatelessWidget {
  final Track track;
  final bool compact;

  const _LiquidQualityBadge({required this.track, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final showBadges =
        context.select<SettingsService, bool>((s) => s.showQualityBadges);
    if (!showBadges) return const SizedBox.shrink();
    final quality = context.select<AudioPlayerService,
        ({String? label, String? detail, StreamQualityTier? tier})>(
      (p) => (
        label: p.qualityLabel,
        detail: p.qualityDetail,
        tier: p.qualityTier,
      ),
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = (quality.label != null && quality.label!.trim().isNotEmpty)
        ? quality.label!.trim().toUpperCase()
        : 'AUDIO';
    final tier = quality.tier ?? StreamQualityTier.standard;
    final detail = quality.detail;

    final Color fg;
    final IconData? icon;
    switch (tier) {
      case StreamQualityTier.atmos:
        fg = isDark ? const Color(0xFFB39DDB) : const Color(0xFF5E35B1);
        icon = Icons.spatial_audio_rounded;
      case StreamQualityTier.hiRes:
        fg = isDark ? const Color(0xFFFFCA28) : const Color(0xFFD97706);
        icon = Icons.high_quality_rounded;
      case StreamQualityTier.lossless:
        fg = Theme.of(context).colorScheme.primary;
        icon = Icons.graphic_eq_rounded;
      case StreamQualityTier.standard:
        fg = isDark ? Colors.white60 : Colors.black54;
        icon = null;
    }

    final badge = GestureDetector(
      onTap: () => showAudioStatsDialog(context),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 10, vertical: compact ? 2 : 4),
        decoration: BoxDecoration(
          color: fg.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: fg.withValues(alpha: 0.42)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: compact ? 11 : 13, color: fg),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: compact ? 9.5 : 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );

    return detail != null && detail.isNotEmpty
        ? Tooltip(message: '$detail (tap for file stats)', child: badge)
        : Tooltip(message: 'Tap for file stats', child: badge);
  }
}

class _LiquidAddonBadge extends StatelessWidget {
  final Track track;
  const _LiquidAddonBadge({required this.track});

  @override
  Widget build(BuildContext context) {
    final showBadges =
        context.select<SettingsService, bool>((s) => s.showQualityBadges);
    if (!showBadges) return const SizedBox.shrink();
    final providerId = context.select<AudioPlayerService, String?>(
      (p) => p.currentProviderAddonId,
    );
    final id = providerId ?? track.addonId;
    if (id == null || id.isEmpty) return const SizedBox.shrink();
    final addons = context.read<AddonService>();
    final name = addons.installedAddons
        .where((a) => a.id == id)
        .map((a) => addons.displayNameFor(a))
        .firstOrNull;
    if (name == null || name.trim().isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        name.trim(),
        style: TextStyle(
          color: isDark ? Colors.white70 : Colors.black87,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LiquidPlayerMenuButton extends StatelessWidget {
  final Track track;
  final AudioPlayerService player;
  final Color color;

  const _LiquidPlayerMenuButton({
    required this.track,
    required this.player,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final radioActive = player.radioSeed != null;
    return GlassPullDownButton(
      icon: Icon(CupertinoIcons.ellipsis, color: color, size: 20),
      buttonWidth: 38,
      buttonHeight: 38,
      useRootOverlay: true,
      items: [
        GlassMenuItem(
          title: s.goToArtist,
          icon: const Icon(CupertinoIcons.person),
          onTap: () => openArtistForTrack(context, track),
        ),
        GlassMenuItem(
          title: s.goToAlbum,
          icon: const Icon(CupertinoIcons.music_albums),
          enabled: trackHasAlbum(track),
          onTap: () => openAlbumForTrack(context, track),
        ),
        GlassMenuItem(
          title: s.addToLibrary,
          icon: const Icon(CupertinoIcons.plus_square),
          onTap: () => showAddTracksToLibrarySheet(context, [track]),
        ),
        if (canDownloadTrack(context, track))
          GlassMenuItem(
            title: s.downloadLabel,
            icon: const Icon(CupertinoIcons.arrow_down_circle),
            onTap: () => downloadTrackWithFeedback(context, track),
          ),
        if (!kIsWeb)
          GlassMenuItem(
            title: radioActive ? s.stopRadio : s.startRadio,
            icon: const Icon(Icons.radio),
            onTap: () => toggleRadio(context, player, track),
          ),
        GlassMenuItem(
          title: 'Share story',
          icon: const Icon(CupertinoIcons.share),
          onTap: () => showNowPlayingStory(context, track),
        ),
        GlassMenuItem(
          title: s.audioStats,
          icon: const Icon(CupertinoIcons.info),
          onTap: () => showAudioStatsDialog(context),
        ),
        GlassMenuItem(
          title: s.audioOutput,
          icon: const Icon(CupertinoIcons.speaker_2),
          onTap: () => openCastOutputSwitcher(context),
        ),
        GlassMenuItem(
          title: s.sleepTimer,
          icon: const Icon(CupertinoIcons.moon_zzz),
          onTap: () => showSleepTimerSheet(context),
        ),
        if (!kIsWeb)
          GlassMenuItem(
            title: 'Immersive 3D Audio',
            icon: const Icon(Icons.surround_sound_outlined),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HrirSettingsPage()),
            ),
          ),
      ],
    );
  }
}
