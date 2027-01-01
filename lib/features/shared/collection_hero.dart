import 'package:flutter/material.dart';

import '../../core/models/collection_treatment.dart';

export '../../core/models/collection_treatment.dart';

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
    this.reduceTransparency = false,
  });

  final bool reduceTransparency;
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
    final retro = treatment == CollectionTreatment.retroAnalog;
    final soft = treatment == CollectionTreatment.softTouch;
    final cyber = treatment == CollectionTreatment.cyberpunk;
    final raised = treatment == CollectionTreatment.soft3d;
    final largeRetro = retro && MediaQuery.textScalerOf(context).scale(20) > 24;
    final flat = contrast || MediaQuery.disableAnimationsOf(context);
    final (night, day, bright, deep) = switch (treatment) {
      CollectionTreatment.amoled => (0xff000000, 0xffffffff, 0xff91f9d6, 0xff005d47),
      CollectionTreatment.monochrome => (0xff141414, 0xfff1f1ef, 0xffffffff, 0xff000000),
      CollectionTreatment.retroAnalog => (0xff282019, 0xffffedcd, 0xffffa46d, 0xff942e0c),
      // Retinted to the Soft Touch palette: warm neutral canvas, muted accent.
      CollectionTreatment.softTouch => (0xff1b1815, 0xfffaf6f1, 0xffe0c3b2, 0xff6e6459),
      CollectionTreatment.cyberpunk => (0xff0b0c20, 0xffedf1ff, 0xff69ffed, 0xff3726af),
      // Retinted to the Soft 3D palette: cool neutral canvas, raised surfaces.
      CollectionTreatment.soft3d => (0xff171a20, 0xffeef1f6, 0xffc3cbff, 0xff59616f),
    };
    final paper = contrast
        ? (dark ? Colors.black : Colors.white)
        : Color(dark ? night : day);
    final ink = dark ? Colors.white : Colors.black;
    final accent = contrast ? ink : Color(dark ? bright : deep);
    final secondary = contrast ? ink : Color.lerp(paper, ink, .72)!;
    final align = mono || retro || cyber || soft ? TextAlign.start : TextAlign.center;

    TextStyle type(double size, FontWeight weight, Color color) => TextStyle(
      fontSize: size,
      fontFamily: Directionality.of(context) == TextDirection.rtl
          ? 'PlexArabic'
          : retro || cyber ? 'SpaceMono' : soft && size >= 27 ? 'Fraunces' : 'Inter',
      fontFamilyFallback: const ['Inter', 'PlexArabic'],
      fontWeight: weight,
      color: color,
      height: 1.2,
    );

    final heading = Semantics(
      header: true,
      child: Text(title, textAlign: align,
          style: type(mono ? 40 : soft ? 34 : 27, FontWeight.w800, ink)),
    );
    final caption = Text(byline, textAlign: align,
        style: type(15, FontWeight.w500, secondary));
    final label = Text(category, textAlign: align,
        style: type(13, FontWeight.w700, accent));
    final OutlinedBorder edge = cyber
        ? BeveledRectangleBorder(borderRadius: BorderRadius.circular(12))
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(mono ? 0 : retro ? 6 : raised ? 18 : 32));
    Widget sleeve(double size, double radius) => SizedBox.square(
      dimension: size,
      child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: artwork),
    );
    final relief = raised && !flat ? [
      BoxShadow(color: Colors.black.withValues(alpha: dark ? .50 : .17),
          offset: const Offset(5, 7), blurRadius: 12),
      BoxShadow(color: Colors.white.withValues(alpha: dark ? .09 : .95),
          offset: const Offset(-4, -4), blurRadius: 10),
    ] : null;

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
            ] else if (retro) ...[
              Row(children: [
                Icon(Icons.album, color: accent, size: 30),
                const SizedBox(width: 12),
                Expanded(child: label),
                for (var i = 0; i < 9; i++)
                  Container(width: 3, height: i % 4 == 0 ? 18 : 10,
                      margin: const EdgeInsetsDirectional.only(start: 4), color: accent),
              ]),
              Divider(color: ink, height: 28),
              if (largeRetro) ...[
                heading,
                const SizedBox(height: 14),
                Row(children: [
                  sleeve(72, 4),
                  const SizedBox(width: 14),
                  Expanded(child: caption),
                ]),
              ] else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                sleeve(96, 4),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [heading, const SizedBox(height: 10), caption])),
              ]),
              Divider(color: ink, height: 32),
            ] else if (soft) ...[
              label,
              const SizedBox(height: 10),
              heading,
              const SizedBox(height: 20),
              AspectRatio(
                aspectRatio: 1.55,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(90), topRight: Radius.circular(90),
                    bottomLeft: Radius.circular(22), bottomRight: Radius.circular(22)),
                  child: FittedBox(fit: BoxFit.cover, child: sleeve(340, 0)),
                ),
              ),
              const SizedBox(height: 16),
              caption,
              const SizedBox(height: 20),
            ] else if (cyber) ...[
              Row(children: [
                Container(color: accent, width: 5, height: 22),
                const SizedBox(width: 10),
                Expanded(child: label),
                Icon(Icons.graphic_eq, color: accent),
              ]),
              const SizedBox(height: 14),
              DecoratedBox(
                decoration: ShapeDecoration(shape: BeveledRectangleBorder(
                  side: BorderSide(color: accent, width: 2),
                  borderRadius: BorderRadius.circular(28))),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ClipPath(
                    clipper: ShapeBorderClipper(shape: BeveledRectangleBorder(
                        borderRadius: BorderRadius.circular(22))),
                    child: AspectRatio(aspectRatio: 1.4,
                        child: FittedBox(fit: BoxFit.cover, child: sleeve(340, 0))),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              heading,
              const SizedBox(height: 8),
              caption,
              const SizedBox(height: 20),
            ] else if (raised) ...[
              Center(child: DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: paper,
                    border: Border.all(color: flat ? ink : secondary.withValues(alpha: .25)),
                    boxShadow: relief),
                child: Padding(padding: const EdgeInsets.all(12),
                    child: sleeve(196, 98)),
              )),
              const SizedBox(height: 28),
              label,
              const SizedBox(height: 8),
              heading,
              const SizedBox(height: 6),
              caption,
              const SizedBox(height: 24),
            ] else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(children: [
                  Positioned.fill(
                    child: FittedBox(fit: BoxFit.cover, child: sleeve(340, 0)),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const AspectRatio(aspectRatio: 1.55, child: SizedBox.expand()),
                    if (!contrast && !reduceTransparency)
                      Container(
                        height: 56,
                        decoration: BoxDecoration(gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [paper.withAlpha(0), paper.withValues(alpha: .94)],
                        )),
                      ),
                    ColoredBox(
                      color: contrast || reduceTransparency ? paper : paper.withValues(alpha: .94),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                        child: Column(children: [
                          label,
                          const SizedBox(height: 6),
                          heading,
                          const SizedBox(height: 6),
                          caption,
                        ]),
                      ),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 16),
            ],
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onPlay,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(playLabel, style: type(16, FontWeight.w700, paper)),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    elevation: relief == null ? 0 : 6,
                    shadowColor: Colors.black54,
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
