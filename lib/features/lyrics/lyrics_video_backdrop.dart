import 'package:flutter/material.dart';

import '../player/widgets/particle_orb_visualizer.dart';

/// The export preview uses the Flutter renderer, so the effect can be rendered
/// into a frame without capturing an iOS platform WebView.
class LyricsVideoBackdrop extends StatelessWidget {
  const LyricsVideoBackdrop(
      {super.key, required this.style, required this.scheme});
  final VisualizerBackdropStyle style;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        VisualizerArtworkBackdrop(
            scheme: scheme,
            style: style,
            strength: 1,
            coverColors: style == VisualizerBackdropStyle.cover),
        const ColoredBox(color: Color(0x59040714)),
      ]);
}

void paintLyricsVideoBackdrop(
  Canvas canvas,
  Size size, {
  required VisualizerBackdropStyle style,
  required ColorScheme scheme,
  required double phase,
}) {
  paintStaticVisualizerBackdrop(canvas, size,
      scheme: scheme,
      style: style,
      strength: 1,
      coverColors: style == VisualizerBackdropStyle.cover,
      phase: phase);
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0x59040714));
}
