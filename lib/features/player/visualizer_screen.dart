import 'dart:async';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:waveforms_audio/waveforms_audio.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/platform_helper.dart';
import 'artwork_theme.dart';
import 'player_seekbar.dart';
import 'widgets/audio_visualizer_layer.dart';
import 'widgets/audio_bend.dart';
import 'widgets/particle_orb_visualizer.dart';
import 'widgets/actual_shader_backdrop.dart';

/// Dedicated fullscreen audio visualiser with live style & motion options.
class VisualizerScreen extends StatefulWidget {
  const VisualizerScreen({super.key});

  @override
  State<VisualizerScreen> createState() => _VisualizerScreenState();
}

class _VisualizerScreenState extends State<VisualizerScreen> {
  AudioMotionPreset _motionPreset = AudioMotionPreset.music;
  bool _showControls = true;
  bool _chromeVisible = true;
  bool _isOsFullscreen = false;
  bool _backdropMenuOpen = false;
  Timer? _inactivityTimer;
  bool _visible = false;
  bool _keepControls = false;

  bool get _isDesktop =>
      !kIsWeb &&
      (PlatformHelper.isWindows ||
          PlatformHelper.isLinux ||
          PlatformHelper.isMacOS);

  @override
  void initState() {
    super.initState();
    if (_isDesktop) {
      unawaited(windowManager.isFullScreen().then((fs) {
        if (mounted) setState(() => _isOsFullscreen = fs);
      }));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    final keepControls = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (_visible == visible && _keepControls == keepControls) return;
    _keepControls = keepControls;
    _visible = visible;
    if (visible) _chromeVisible = true;
    _resetInactivityTimer();
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (!_visible || _keepControls || _backdropMenuOpen) return;
    _inactivityTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _chromeVisible) {
        setState(() => _chromeVisible = false);
      }
    });
  }

  void _onUserActivity() {
    if (!_chromeVisible && mounted) {
      setState(() => _chromeVisible = true);
    }
    _resetInactivityTimer();
  }

  Future<void> _toggleOsFullscreen() async {
    if (!_isDesktop) return;
    final next = !_isOsFullscreen;
    await windowManager.setFullScreen(next);
    if (mounted) setState(() => _isOsFullscreen = next);
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    if (_isDesktop && _isOsFullscreen) {
      unawaited(windowManager.setFullScreen(false));
    }
    super.dispose();
  }

  static const _plainBackground = Color(0xFF090A0F);
  static const _none = 'none';

  static final List<VisualizerStyleOption> _activeStyles =
      AudioVisualizerView.styles.where((s) => s.id != 'off').toList();

  @override
  Widget build(BuildContext context) {
    final mediaSize = MediaQuery.sizeOf(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final fade = reduced ? Duration.zero : const Duration(milliseconds: 220);
    final isCompactLandscape =
        mediaSize.width > mediaSize.height && mediaSize.shortestSide < 700;
    final track =
        context.select<AudioPlayerService, Track?>((p) => p.currentTrack);
    final settings = context.watch<SettingsService>();
    final currentStyle =
        settings.visualizerStyle == 'off' ? 'orb' : settings.visualizerStyle;

    final plainBackdrop = settings.visualizerPlainBackdrop;
    final usePreset = settings.visualizerArtworkGradient;
    final coverForBackground = usePreset || settings.useDynamicPlayerColors;
    final coverForOrb =
        currentStyle == 'voiceOrb' && settings.liquidVoiceOrbCoverPalette;

    final orbStyle = const ['particleOrb', 'voiceOrb', 'orb', 'liquidOrb']
        .contains(currentStyle);
    final player = context.read<AudioPlayerService>();
    final playing = context
        .select<AudioPlayerService, bool>((p) => p.isPlaying && !p.isBuffering);
    return AudioBendDriver(
      source: player.pcmStream,
      sourceKey: track?.id,
      active: !kIsWeb && !reduced &&
          playing &&
          ((!plainBackdrop && usePreset && settings.visualizerBackgroundBend) ||
              (orbStyle && settings.visualizerOrbBend)),
      builder: (context, bend) => ArtworkTheme.withPalette(
        imageUrl: track?.displayImage,
        enabled: coverForBackground || coverForOrb,
        builder: (context, themed, artwork) {
          final scheme =
              coverForBackground ? themed : Theme.of(context).colorScheme;
          final colors = <Color>[
            scheme.primary,
            scheme.secondary,
            scheme.tertiary,
          ];

          return Focus(
            autofocus: true,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent || event is KeyRepeatEvent) {
                _onUserActivity();
              }
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.keyF) {
                _toggleOsFullscreen();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: MouseRegion(
              onHover: (_) => _onUserActivity(),
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => _onUserActivity(),
                onPointerMove: (_) => _onUserActivity(),
                child: Scaffold(
                  backgroundColor: _plainBackground,
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (plainBackdrop)
                        const ColoredBox(
                          key: ValueKey('visualizer-plain-backdrop'),
                          color: _plainBackground,
                        )
                      else if (usePreset)
                        Positioned.fill(
                          child: ActualShaderBackdrop(
                            scheme: scheme,
                            imageUrl: track?.displayImage,
                            audioBend:
                                settings.visualizerBackgroundBend ? bend : null,
                            strength: settings.visualizerColorStrength,
                            coverColors: settings.visualizerCoverPalette,
                            style: VisualizerBackdropStyle.fromId(
                                settings.visualizerBackdropStyle),
                          ),
                        )
                      else ...[
                        if (track?.albumCover != null &&
                            track!.albumCover!.isNotEmpty)
                          Positioned.fill(
                            child: Opacity(
                              opacity: 0.22,
                              child: ImageFiltered(
                                imageFilter:
                                    ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                                child: CachedNetworkImage(
                                  imageUrl: track.albumCover!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 200,
                                ),
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment.center,
                                radius: 1.1,
                                colors: [
                                  scheme.primary.withValues(alpha: 0.14),
                                  const Color(0xCC090A0F),
                                  const Color(0xF206070B),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: EdgeInsets.only(
                              top: MediaQuery.viewPaddingOf(context).top),
                          child: Column(
                            children: [
                              // Top Bar (auto-hides after 5s of inactivity)
                              AnimatedOpacity(
                                opacity: _chromeVisible ? 1.0 : 0.0,
                                duration: fade,
                                child: IgnorePointer(
                                  ignoring: !_chromeVisible,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.fromLTRB(12, 8, 16, 4),
                                    child: Row(
                                      children: [
                                        IconButton(
                                          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                                          icon: const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 32,
                                            color: Colors.white,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                        ),
                                        if (track?.albumCover != null &&
                                            track!.albumCover!.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: CachedNetworkImage(
                                              imageUrl: track.albumCover!,
                                              width: 38,
                                              height: 38,
                                              fit: BoxFit.cover,
                                              memCacheWidth: 100,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                track?.title ??
                                                    'Audio Visualiser',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              if (track != null)
                                                Text(
                                                  track.artist,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white60,
                                                    fontSize: 12.5,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip: 'Background style',
                                          icon: const Icon(
                                              Icons.wallpaper_rounded,
                                              color: Colors.white),
                                          style: IconButton.styleFrom(
                                            backgroundColor: Colors.black
                                                .withValues(alpha: 0.24),
                                            minimumSize: const Size(40, 40),
                                          ),
                                          // Leave the top of the menu visible so None
                                          // is always reachable without first scrolling.
                                          onOpened: () {
                                            _backdropMenuOpen = true;
                                            _resetInactivityTimer();
                                          },
                                          onCanceled: () {
                                            _backdropMenuOpen = false;
                                            _onUserActivity();
                                          },
                                          onSelected: (style) {
                                            _backdropMenuOpen = false;
                                            _onUserActivity();
                                            unawaited(style == _none
                                                ? settings
                                                    .hideVisualizerBackdrop()
                                                : settings
                                                    .selectVisualizerBackdrop(
                                                        style));
                                          },
                                          itemBuilder: (_) => [
                                            CheckedPopupMenuItem(
                                              value: _none,
                                              checked: plainBackdrop,
                                              child: const Text('None'),
                                            ),
                                            for (final style
                                                in VisualizerBackdropStyle
                                                    .menuOrder)
                                              CheckedPopupMenuItem(
                                                value: style.name,
                                                checked: !plainBackdrop &&
                                                    usePreset &&
                                                    VisualizerBackdropStyle
                                                            .fromId(settings
                                                                .visualizerBackdropStyle) ==
                                                        style,
                                                child: Text(style.label),
                                              ),
                                          ],
                                        ),
                                        // Motion preset picker
                                        PopupMenuButton<String>(
                                          tooltip: 'Motion Preset',
                                          icon: const Icon(Icons.tune_rounded,
                                              color: Colors.white70),
                                          onOpened: () {
                                            _backdropMenuOpen = true;
                                            _resetInactivityTimer();
                                          },
                                          onCanceled: () {
                                            _backdropMenuOpen = false;
                                            _onUserActivity();
                                          },
                                          onSelected: (choice) {
                                            _backdropMenuOpen = false;
                                            _onUserActivity();
                                            if (choice == 'background-bend') {
                                              unawaited(settings
                                                  .setVisualizerBackgroundBend(
                                                      !settings
                                                          .visualizerBackgroundBend));
                                            } else if (choice == 'orb-bend') {
                                              unawaited(
                                                  settings.setVisualizerOrbBend(
                                                      !settings
                                                          .visualizerOrbBend));
                                            } else {
                                              setState(() => _motionPreset =
                                                  AudioMotionPreset.values
                                                      .byName(choice));
                                            }
                                          },
                                          itemBuilder: (_) => [
                                            for (final p
                                                in AudioMotionPreset.values)
                                              PopupMenuItem(
                                                value: p.name,
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      _motionPreset == p
                                                          ? Icons.check_rounded
                                                          : Icons
                                                              .circle_outlined,
                                                      size: 16,
                                                      color: _motionPreset == p
                                                          ? scheme.primary
                                                          : null,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      p.name[0].toUpperCase() +
                                                          p.name.substring(1),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            const PopupMenuDivider(),
                                            CheckedPopupMenuItem<String>(
                                              value: 'background-bend',
                                              checked: settings
                                                  .visualizerBackgroundBend,
                                              child: const Text(
                                                  'Audio-reactive background'),
                                            ),
                                            CheckedPopupMenuItem<String>(
                                              value: 'orb-bend',
                                              checked:
                                                  settings.visualizerOrbBend,
                                              child: const Text(
                                                  'Strong orb deformation'),
                                            ),
                                          ],
                                        ),
                                        IconButton(
                                          tooltip: _showControls
                                              ? 'Hide options'
                                              : 'Show options',
                                          icon: Icon(
                                            _showControls
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: Colors.white70,
                                          ),
                                          onPressed: () => setState(() =>
                                              _showControls = !_showControls),
                                        ),
                                        if (_isDesktop)
                                          IconButton(
                                            tooltip: _isOsFullscreen
                                                ? 'Exit Fullscreen'
                                                : 'Fullscreen',
                                            icon: Icon(
                                              _isOsFullscreen
                                                  ? Icons
                                                      .fullscreen_exit_rounded
                                                  : Icons.fullscreen_rounded,
                                              color: Colors.white70,
                                            ),
                                            onPressed: _toggleOsFullscreen,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // Fullscreen Visualiser Canvas
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(
                                      () => _showControls = !_showControls),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 8),
                                        child: AudioBendSurface(
                                          signal:
                                              orbStyle && settings.visualizerOrbBend
                                                  ? bend
                                                  : null,
                                          orb: true,
                                          child: TickerMode(
                                            enabled: !reduced,
                                            child: AudioVisualizerView(
                                              // Freeze the selected style without consuming PCM.
                                              preview: reduced,
                                              styleOverride: currentStyle,
                                              motionPreset: _motionPreset,
                                              showWhenOff: true,
                                              colors: colors,
                                              voiceOrbCoverPalette:
                                                  coverForOrb ? artwork : null,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (settings.visualizerLyrics)
                                        _CurrentLyricOverlay(
                                          showStatus: _chromeVisible,
                                          compact: isCompactLandscape,
                                        ),
                                    ],
                                  ),
                                ),
                              ),

                              // Style options + playback controls
                              if (_showControls)
                                AnimatedOpacity(
                                  opacity: _chromeVisible ? 1.0 : 0.0,
                                  duration: fade,
                                  child: IgnorePointer(
                                    ignoring: !_chromeVisible,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          height: isCompactLandscape ? 36 : 44,
                                          child: ListView.separated(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 20),
                                            scrollDirection: Axis.horizontal,
                                            itemCount: _activeStyles.length + 1,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: 8),
                                            itemBuilder: (context, index) {
                                              if (index == 0) {
                                                return _LyricsToggle(
                                                  enabled: settings.visualizerLyrics,
                                                  onChanged: settings.setVisualizerLyrics,
                                                );
                                              }
                                              final style =
                                                  _activeStyles[index - 1];
                                              final selected =
                                                  currentStyle == style.id;
                                              return ChoiceChip(
                                                label: Text(style.label),
                                                selected: selected,
                                                backgroundColor: Colors.white
                                                    .withValues(alpha: 0.08),
                                                selectedColor: scheme.primary
                                                    .withValues(alpha: 0.28),
                                                side: BorderSide(
                                                  color: selected
                                                      ? scheme.primary
                                                      : Colors.white.withValues(
                                                          alpha: 0.12),
                                                ),
                                                labelStyle: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                  color: selected
                                                      ? Colors.white
                                                      : Colors.white70,
                                                ),
                                                onSelected: (_) =>
                                                    settings.setVisualizerStyle(
                                                        style.id),
                                              );
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                            height:
                                                isCompactLandscape ? 4 : 10),
                                        _VisualizerBottomControls(
                                          accentColor: scheme.primary,
                                          seekbarStyle: settings.seekbarStyle,
                                          seekbarHeight: settings.seekbarHeight,
                                          wavyAmplitude: settings.wavyAmplitude,
                                          compact: isCompactLandscape,
                                        ),
                                      ],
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
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LyricsToggle extends StatelessWidget {
  const _LyricsToggle({required this.enabled, required this.onChanged});
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return FilterChip(
      key: const ValueKey('visualizer-lyrics-toggle'),
      avatar: Icon(Icons.lyrics_outlined, size: 16,
          color: enabled ? Colors.black : Colors.white),
      showCheckmark: false,
      label: Text(ar ? 'الكلمات' : 'Lyrics'),
      tooltip: ar ? 'عرض السطر المتزامن' : 'Show synced lyrics',
      labelStyle: TextStyle(
        fontSize: 12.5,
        color: enabled ? Colors.black : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      selected: enabled,
      onSelected: onChanged,
      selectedColor: Colors.white,
      backgroundColor: Colors.black54,
      side: const BorderSide(color: Colors.white38),
    );
  }
}

class _CurrentLyricOverlay extends StatelessWidget {
  const _CurrentLyricOverlay({required this.showStatus, required this.compact});

  final bool showStatus, compact;

  @override
  Widget build(BuildContext context) {
    // The player already applies the song's timing offset. Only rebuild this
    // small subtree when the current text or loading state actually changes.
    final (line, loading) = context.select<AudioPlayerService, (String, bool)>((p) {
      final i = p.currentLyricIndex;
      final rows = p.lyrics;
      if (i >= 0 && i < rows.length && rows[i].hasTimestamp) {
        return (rows[i].text.trim(), false);
      }
      return ('', p.isFetchingLyrics);
    });
    if (line.isEmpty && !showStatus) return const SizedBox.shrink();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final text = line.isNotEmpty
        ? line
        : loading
            ? (ar ? 'جارٍ تحميل الكلمات…' : 'Loading lyrics…')
            : (ar ? 'لا يوجد سطر متزامن الآن' : 'No synced line right now');
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, compact ? 2 : 16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 620),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 4 : 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: const Color(0xC0101014),
            ),
            child: Text(
              text,
              key: const ValueKey('visualizer-current-lyric'),
              textAlign: TextAlign.center,
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: line.isEmpty ? 14 : (compact ? 16 : 19),
                color: line.isEmpty ? Colors.white70 : Colors.white,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VisualizerBottomControls extends StatelessWidget {
  final Color accentColor;
  final String seekbarStyle;
  final double seekbarHeight;
  final double wavyAmplitude;
  final bool compact;

  const _VisualizerBottomControls({
    required this.accentColor,
    required this.seekbarStyle,
    required this.seekbarHeight,
    required this.wavyAmplitude,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final state =
        context.select<AudioPlayerService, ({bool isPlaying, String trackId})>(
      (p) => (
        isPlaying: p.isPlaying,
        trackId: p.currentTrack?.id.toString() ?? 'vis',
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, compact ? 6 : 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<Duration>(
            valueListenable: player.positionNotifier,
            builder: (_, __, ___) => PlayerSeekBar(
              style: seekbarStyle,
              value: player.sliderValue,
              bufferedValue: player.bufferedSliderValue,
              seed: state.trackId,
              isDark: true,
              isPlaying: state.isPlaying,
              accentColor: accentColor,
              trackHeight: seekbarHeight,
              wavyAmplitude: wavyAmplitude,
              onChanged: player.seekToSlider,
            ),
          ),
          SizedBox(height: compact ? 2 : 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.skip_previous_rounded,
                    color: Colors.white, size: compact ? 26 : 32),
                onPressed: player.previousTrack,
              ),
              const SizedBox(width: 20),
              IconButton(
                icon: Icon(
                  state.isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                  color: Colors.white,
                  size: compact ? 38 : 50,
                ),
                onPressed: player.togglePlayPause,
              ),
              const SizedBox(width: 20),
              IconButton(
                icon: Icon(Icons.skip_next_rounded,
                    color: Colors.white, size: compact ? 26 : 32),
                onPressed: player.nextTrack,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
