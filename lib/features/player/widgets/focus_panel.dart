import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/models/player_design.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/settings_service.dart';
import 'audio_visualizer_layer.dart';

/// Preview cards use resting visualizers or original sample lines. Only live
/// timed lines can invoke the player's existing seek method.
class FocusPanel extends StatelessWidget {
  const FocusPanel({
    super.key,
    required this.design,
    required this.dark,
    required this.artwork,
    this.preview = false,
    this.active = true,
  });

  final PlayerDesign design;
  final bool dark, preview, active;
  final Widget artwork;

  static final _example = [
    LyricLine(timestamp: const Duration(seconds: 1), text: 'The city falls quiet'),
    LyricLine(timestamp: const Duration(seconds: 5), text: 'We follow the last light'),
    LyricLine(timestamp: const Duration(seconds: 9), text: 'Past the river bend'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final ink = dark ? Colors.white : Colors.black;
    final cover = ClipRRect(borderRadius: BorderRadius.circular(12), child: artwork);
    if (design == PlayerDesign.visualizer) {
      final style = settings.visualizerStyle;
      if (style == 'off' || kIsWeb) {
        return _fallback(cover, kIsWeb ? (ar ? 'المؤثرات غير متاحة' : 'Visualizer unavailable')
            : (ar ? 'المؤثرات متوقفة' : 'Visualizer off'), ink);
      }
      final staticFrame = preview || !active || MediaQuery.disableAnimationsOf(context);
      return TickerMode(
        enabled: !staticFrame,
        child: RepaintBoundary(
          child: AudioVisualizerView(
            key: ValueKey((style, staticFrame)),
            preview: staticFrame,
            lightSurface: !dark,
            styleOverride: style,
            colors: [Theme.of(context).colorScheme.primary, ink],
          ),
        ),
      );
    }

    final player = preview ? null : context.watch<AudioPlayerService>();
    final lines = player?.lyrics ?? _example;
    if (lines.isEmpty) {
      return _fallback(cover, player?.isFetchingLyrics == true
          ? (ar ? 'جارٍ تحميل الكلمات…' : 'Loading lyrics…')
          : (ar ? 'الكلمات غير متاحة' : 'No lyrics available'), ink);
    }
    final current = player?.currentLyricIndex ?? 1;
    final timed = current >= 0 && current < lines.length && lines[current].hasTimestamp;
    final start = timed && current > 0 ? current - 1 : 0;
    final finish = timed ? (current + 2).clamp(0, lines.length) : lines.length;
    final centered = settings.lyricsCentered;
    final dim = MediaQuery.highContrastOf(context)
        ? .82 : settings.lyricsDimOpacity.clamp(.46, .88).toDouble();

    return ListView.builder(
      key: ValueKey((player?.currentTrack?.id, start)),
      shrinkWrap: true,
      primary: false,
      padding: EdgeInsets.zero,
      itemCount: finish - start,
      itemBuilder: (context, i) {
        final index = start + i;
        final line = lines[index];
        final selected = timed && current == index;
        final canSeek = player != null && line.hasTimestamp;
        return Semantics(
          selected: selected,
          button: canSeek,
          child: InkWell(
            onTap: canSeek ? () => player.seekToLyric(index) : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: centered ? Alignment.center : AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
              child: Text(line.text,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  height: 1.18,
                  fontSize: settings.lyricsFontSize + (selected ? 7 : 1),
                  color: ink.withValues(alpha: selected || !timed ? 1 : dim),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _fallback(Widget cover, String message, Color ink) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(child: AspectRatio(aspectRatio: 1, child: cover)),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center, style: TextStyle(color: ink)),
    ],
  );
}
