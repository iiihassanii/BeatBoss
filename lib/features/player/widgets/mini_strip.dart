import '../../../core/models/player_controls.dart';
import '../../../core/services/settings_service.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/mini_player_design.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/media_card.dart' show CoverArt;
import 'mini_player_vinyl.dart';

/// Only this adapter talks to transport. Preview strips have no audio handles.
class LiveMiniStrip extends StatelessWidget {
  const LiveMiniStrip({
    super.key, required this.design, required this.track, required this.player,
    required this.open, this.narrow = false, this.vinyl = false,
  });

  final MiniPlayerDesign design;
  final Track track;
  final AudioPlayerService player;
  final VoidCallback open;
  final bool narrow, vinyl;

  @override
  Widget build(BuildContext context) {
    final (playing, buffering, duration) = context.select<AudioPlayerService,
        (bool, bool, Duration)>((p) => (p.isPlaying, p.isBuffering, p.duration));
    final swipe = context.select<SettingsService, TrackSwipe>((s) => s.trackSwipe);
    return GestureDetector(
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -280) open();
      },
      onHorizontalDragEnd: swipe == TrackSwipe.off ? null : (details) {
        final velocity = (details.primaryVelocity ?? 0) * (swipe == TrackSwipe.reverse ? -1 : 1);
        if (velocity < -320) player.nextTrack();
        if (velocity > 320) player.previousTrack();
      },
      child: MiniStrip(
        design: design, track: track, playing: playing, buffering: buffering,
        narrow: narrow, vinyl: vinyl,
        onOpen: open, onToggle: player.togglePlayPause, onNext: player.nextTrack,
        position: player.positionNotifier, duration: duration,
      ),
    );
  }
}

class MiniStrip extends StatelessWidget {
  const MiniStrip({
    super.key, required this.design, required this.track, this.playing = false,
    this.buffering = false, this.narrow = false, this.vinyl = false,
    this.onOpen, this.onToggle, this.onNext, this.position, this.duration,
  });

  final MiniPlayerDesign design;
  final Track track;
  final bool playing, buffering, narrow, vinyl;
  final VoidCallback? onOpen, onToggle, onNext;
  final ValueNotifier<Duration>? position;
  final Duration? duration;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final compact = design == MiniPlayerDesign.compact;
    final art = design == MiniPlayerDesign.artwork;
    final glass = design == MiniPlayerDesign.glass;
    final floating = design == MiniPlayerDesign.floating;
    final contrast = MediaQuery.highContrastOf(context);
    final transparent = glass && !contrast && !MediaQuery.disableAnimationsOf(context);
    final surface = art ? Colors.black : Color.alphaBlend(
        colors.primary.withValues(alpha: glass ? .14 : floating ? .10 : .035),
        colors.surface.withValues(alpha: 1));
    final ink = art || dark ? Colors.white : Colors.black;
    final accent = AppTheme.labelAccent(colors.primary, surface);
    final radius = BorderRadius.circular(glass ? 30 : floating ? 19 : art ? 14 : compact ? 9 : 0);
    final size = glass ? 40.0 : 42.0;
    Widget cover() => CoverArt(imageUrl: track.displayImage, seed: track.title, iconSize: 20);

    Widget progress(double value) => LinearProgressIndicator(
      value: value, minHeight: 2.5,
      color: art ? Colors.white : accent,
      backgroundColor: ink.withValues(alpha: .15),
    );

    final body = Material(
      color: surface.withValues(alpha: transparent ? .83 : 1),
      child: Stack(fit: StackFit.expand, children: [
        if (art) ...[
          ExcludeSemantics(child: cover()),
          const DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xe6000000), Color(0x99000000)]),
          )),
        ],
        Padding(
          padding: EdgeInsetsDirectional.only(start: glass ? 10 : 8, end: 6),
          child: LayoutBuilder(builder: (context, bounds) {
            final small = narrow || bounds.maxWidth < 255;
            final large = MediaQuery.textScalerOf(context).scale(14) > 17;
            return Row(children: [
              Expanded(child: Semantics(
                button: true,
                label: 'Open Now Playing, ${track.title}, ${track.artist}',
                excludeSemantics: true,
                onTap: onOpen,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onOpen,
                  child: SizedBox.expand(child: Row(children: [
                    if (!compact && !art && bounds.maxWidth >= 172) ...[
                      if (glass && vinyl)
                        MiniPlayerVinyl(
                          key: ValueKey(track.id), size: size,
                          playing: playing && !buffering,
                          label: SizedBox.square(dimension: 22, child: cover()),
                        )
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(glass ? 24 : floating ? 12 : 5),
                          child: SizedBox.square(dimension: size, child: cover()),
                        ),
                      const SizedBox(width: 9),
                    ],
                    if (compact) ...[
                      Icon(Icons.graphic_eq_rounded, color: accent, size: 20),
                      const SizedBox(width: 6),
                    ],
                    Expanded(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: ink, fontSize: 14, height: 1.1,
                                fontWeight: FontWeight.w700)),
                        if (!compact && !large) ...[
                          const SizedBox(height: 3),
                          Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: ink.withValues(alpha: art || contrast ? 1 : .76),
                                  fontSize: 12, height: 1.1)),
                        ],
                      ],
                    )),
                  ])),
                ),
              )),
              IconButton(
                tooltip: playing ? 'Pause' : 'Play',
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(44),
                  backgroundColor: floating ? accent : Colors.transparent,
                  foregroundColor: floating ? AppTheme.labelAccent(surface, accent) : ink,
                ),
                onPressed: onToggle ?? () {},
                icon: buffering
                    ? const SizedBox.square(dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill, size: 20),
              ),
              if (!small && !compact)
                IconButton(
                  tooltip: 'Next', color: ink, onPressed: onNext ?? () {},
                  style: IconButton.styleFrom(minimumSize: const Size.square(44)),
                  icon: const Icon(CupertinoIcons.forward_fill, size: 18),
                ),
            ]);
          }),
        ),
        Positioned(bottom: glass ? 3 : 0, left: glass ? 24 : 0, right: glass ? 24 : 0,
          child: position == null ? progress(.425) : ValueListenableBuilder<Duration>(
            valueListenable: position!,
            builder: (_, value, __) {
              final total = duration?.inMilliseconds ?? 0;
              return progress(total <= 0 ? 0 : (value.inMilliseconds / total).clamp(0.0, 1.0));
            },
          ),
        ),
      ]),
    );

    return Center(child: SizedBox(
      height: compact ? 48 : 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: glass ? Border.all(color: ink.withValues(alpha: .24)) : null,
          boxShadow: floating ? const [BoxShadow(color: Colors.black26,
              blurRadius: 8, offset: Offset(0, 3))] : null,
        ),
        child: ClipRRect(borderRadius: radius, child: transparent
            ? BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: body)
            : body),
      ),
    ));
  }
}
