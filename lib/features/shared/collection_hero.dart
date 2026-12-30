import 'package:flutter/material.dart';

/// Candidate collection treatments. Keep out of the active style selector
/// until the corresponding routes and persisted overrides are implemented.
enum CollectionTreatment { amoled, monochrome }

/// A single collection header for Home, detail pages and isolated previews.
/// Callers provide artwork and actions. This widget never reads playback.
class CollectionHero extends StatelessWidget {
  const CollectionHero({
    super.key,
    required this.treatment,
    required this.artwork,
    required this.title,
    required this.byline,
    required this.category,
    required this.playLabel,
    required this.shuffleLabel,
    required this.onPlay,
    required this.onShuffle,
  });

  final CollectionTreatment treatment;
  final Widget artwork;
  final String title;
  final String byline;
  final String category;
  final String playLabel;
  final String shuffleLabel;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final mono = treatment == CollectionTreatment.monochrome;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final contrast = MediaQuery.highContrastOf(context);
    final paper = dark
        ? (mono && !contrast ? const Color(0xff141414) : Colors.black)
        : (mono && !contrast ? const Color(0xfff1f1ef) : Colors.white);
    final ink = dark ? Colors.white : Colors.black;
    final accent = mono || contrast
        ? ink
        : dark ? const Color(0xff91f9d6) : const Color(0xff005d47);
    final secondary = contrast ? ink : Color.lerp(paper, ink, .72)!;
    final align = mono ? TextAlign.start : TextAlign.center;

    TextStyle type(double size, FontWeight weight, Color color) => TextStyle(
      fontSize: size,
      fontFamily: 'Inter',
      fontFamilyFallback: const ['PlexArabic'],
      fontWeight: weight,
      color: color,
      height: 1.2,
    );

    final heading = Semantics(
      header: true,
      child: Text(title, textAlign: align,
          style: type(mono ? 40 : 27, FontWeight.w800, ink)),
    );
    final caption = Text(byline, textAlign: align,
        style: type(15, FontWeight.w500, secondary));
    final label = Text(category, textAlign: align,
        style: type(13, FontWeight.w700, accent));
    final edge = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(mono ? 0 : 32));

    return Material(
      color: paper,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mono) ...[
              Divider(height: 3, thickness: 3, color: ink),
              const SizedBox(height: 16),
              label,
              const SizedBox(height: 10),
              heading,
              const SizedBox(height: 18),
              Row(children: [
                SizedBox.square(
                  dimension: 88,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      .2126, .7152, .0722, 0, 0,
                      .2126, .7152, .0722, 0, 0,
                      .2126, .7152, .0722, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
                    child: artwork,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: caption),
              ]),
              Divider(height: 36, color: ink),
            ] else ...[
              label,
              const SizedBox(height: 22),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 276),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: artwork,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              heading,
              const SizedBox(height: 6),
              caption,
              const SizedBox(height: 24),
            ],
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onPlay,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(playLabel, style: type(16, FontWeight.w700, paper)),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: paper,
                    minimumSize: const Size(48, 52),
                    shape: edge,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.outlined(
                onPressed: onShuffle,
                tooltip: shuffleLabel,
                icon: const Icon(Icons.shuffle_rounded),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(52),
                  foregroundColor: ink,
                  side: BorderSide(color: secondary),
                  shape: edge,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
