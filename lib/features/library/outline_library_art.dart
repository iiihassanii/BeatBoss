import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/reference_theme.dart';

class OutlineDots extends CustomPainter {
  const OutlineDots();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ReferenceTheme.ink.withValues(alpha: .19);
    for (var x = 9.0; x < size.width; x += 14) {
      for (var y = 9.0; y < size.height; y += 14) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(OutlineDots oldDelegate) => false;
}

/// Decorative art, not a profile image or an album cover.
class OutlineLibraryArt extends StatelessWidget {
  const OutlineLibraryArt({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
        child: SizedBox(
            height: 142,
            width: double.infinity,
            child: CustomPaint(painter: _LibraryArtPainter())),
      );
}

class _LibraryArtPainter extends CustomPainter {
  const _LibraryArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.drawRect(
        frame,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xFF31264D), Color(0xFF21192E), Color(0xFF4C3565)],
          ).createShader(frame));
    final random = math.Random(17);
    for (var n = 0; n < 150; n++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.drawCircle(
          Offset(x, y),
          .35 + random.nextDouble() * 1.2,
          Paint()
            ..color = ReferenceTheme.lavender
                .withValues(alpha: .10 + random.nextDouble() * .25));
    }
    final center = Offset(size.width * .66, size.height * .57);
    final radius = size.height * .64;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.21);
    for (var i = 0; i < 24; i++) {
      final r = radius * (1 - i / 25);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset.zero, width: r * 2.7, height: r * 1.58),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = i % 6 == 0 ? 1.6 : .8
            ..color = (i % 6 == 0 ? ReferenceTheme.lavender : Colors.white)
                .withValues(alpha: i % 6 == 0 ? .56 : .2));
    }
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 47, height: 30),
        Paint()..color = ReferenceTheme.lime);
    canvas.drawCircle(Offset.zero, 3, Paint()..color = ReferenceTheme.ink);
    canvas.restore();
    final waveform = Path();
    for (var x = 0.0; x <= size.width; x += 2) {
      final y = size.height * .68 + math.sin(x / 12) * math.sin(x / 36) * 14;
      if (x == 0) {
        waveform.moveTo(x, y);
      } else {
        waveform.lineTo(x, y);
      }
    }
    canvas.drawPath(
        waveform,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = ReferenceTheme.lime.withValues(alpha: .77));
  }

  @override
  bool shouldRepaint(_LibraryArtPainter oldDelegate) => false;
}
