import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:beatboss/features/player/widgets/lock_screen_artwork.dart';
import 'package:beatboss/features/player/widgets/particle_orb_visualizer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('retains the cover and varies the surrounding still by preset',
      () async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(58, 42);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFCD5424));
    final picture = recorder.endRecording();
    final cover = await picture.toImage(58, 42);
    final coverBytes =
        (await cover.toByteData(format: ui.ImageByteFormat.png))!;
    final provider = MemoryImage(coverBytes.buffer.asUint8List());
    cover.dispose();
    picture.dispose();

    Future<Uint8List> sample(VisualizerBackdropStyle style,
        {bool coverPalette = false}) async {
      final bytes = await LockScreenArtwork.compose(
        provider: provider,
        style: style,
        useCoverColors: coverPalette,
        strength: 0.85,
      );
      expect(bytes, isNotNull);
      final codec = await ui.instantiateImageCodec(bytes!);
      final image = (await codec.getNextFrame()).image;
      expect((image.width, image.height), (640, 640));
      final pixels = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
      codec.dispose();
      const center = (320 * 640 + 320) * 4;
      expect(pixels.sublist(center, center + 4), [0xCD, 0x54, 0x24, 0xFF]);
      return pixels;
    }

    final grain = await sample(VisualizerBackdropStyle.grain);
    final warp = await sample(VisualizerBackdropStyle.warp);
    final warpWithCover =
        await sample(VisualizerBackdropStyle.warp, coverPalette: true);
    expect(grain, isNot(orderedEquals(warp)));
    expect(warp, isNot(orderedEquals(warpWithCover)));
  });

  test('an undecodable cover keeps original system artwork', () async {
    expect(
        await LockScreenArtwork.compose(
          provider: MemoryImage(Uint8List.fromList([4, 8, 15, 16, 23, 42])),
          style: VisualizerBackdropStyle.cover,
          useCoverColors: true,
          strength: 0.85,
        ),
        isNull);
  });
}
