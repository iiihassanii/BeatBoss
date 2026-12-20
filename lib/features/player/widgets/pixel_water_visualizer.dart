import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A low-resolution waterline. Real audio raises the crests and lights up the
/// reflection; reduced-motion users get the still artwork.
class PixelWaterVisualizer extends StatelessWidget {
  const PixelWaterVisualizer(
      {super.key, required this.levels, required this.colors});

  final Stream<double> levels;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return StreamBuilder<double>(
      stream: reduced ? null : levels,
      builder: (context, data) => CustomPaint(
        painter: PixelWaterPainter(data.data ?? 0, colors),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class PixelWaterPainter extends CustomPainter {
  const PixelWaterPainter(this.level, this.colors);

  final double level;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final energy = level.isFinite ? level.clamp(0.0, 1.0) : 0.0;
    final cell = math.max(2.0, (size.width / 76).floorToDouble());
    final cols = (size.width / cell).floor();
    final x0 = (size.width - cols * cell) / 2;
    final y0 = (size.height * 0.48 / cell).floor() * cell;
    final first =
        Color.lerp(const Color(0xFF03B9FF), colors.firstOrNull, 0.24)!;
    final last = Color.lerp(const Color(0xFF33FFCB), colors.lastOrNull, 0.28)!;
    final paint = Paint()..isAntiAlias = false;
    for (var x = 0; x < cols; x++) {
      final phase = x / math.max(1, cols - 1);
      final envelope = math.sin(phase * math.pi);
      final wave = math.sin(phase * 20 + energy * 6) +
          math.sin(phase * 12 - energy * 4) * 0.56;
      final crest = (wave * (0.9 + energy * 7) * envelope).round();
      final hue = Color.lerp(first, last, phase)!;
      final depth = math.min(18, size.height ~/ (cell * 4));
      for (var y = 0; y <= depth; y++) {
        final shimmer = ((x * 17 + y * 43) % 31) / 31;
        if (y > 2 && shimmer < y / (depth + 2)) continue;
        final alpha =
            y == 0 ? 0.97 : (0.46 + energy * 0.23) * (1 - y / (depth + 2));
        paint.color = hue.withValues(alpha: alpha);
        canvas.drawRect(
            Rect.fromLTWH(x0 + x * cell, y0 + (y - crest) * cell, cell, cell),
            paint);
      }
      if ((x * 11) % 17 < 2) {
        paint.color = hue.withValues(alpha: 0.38 + energy * 0.30);
        canvas.drawRect(
            Rect.fromLTWH(x0 + x * cell,
                y0 - (crest + 3 + ((x * 3) % 5)) * cell, cell, cell),
            paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PixelWaterPainter oldDelegate) =>
      oldDelegate.level != level || !identical(oldDelegate.colors, colors);
}
