import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/features/player/widgets/liquid_voice_orb.dart';
import 'package:beatboss/features/player/widgets/particle_orb_visualizer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waveforms_audio/waveforms_audio.dart';

const _frame = ValueKey('liquid-orb-capture');

Future<Uint8List> _read(WidgetTester tester, String suffix) async {
  return (await tester.runAsync(() async {
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(_frame));
    final image = await boundary.toImage();
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      final path = Platform.environment['BEATBOSS_VISUALIZER_PREVIEW_DIR'];
      if (path != null)
        await File('$path/liquid-voice-orb-$suffix.png').writeAsBytes(data);
      return data;
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  testWidgets(
      'loads the real fragment shader and renders responsive and reduced-motion frames',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final levels = StreamController<double>.broadcast();
    Widget surface(
            {bool reduced = false, bool liquid = true, ColorScheme? artwork}) =>
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
              builder: (context) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(disableAnimations: reduced),
                    child: RepaintBoundary(
                        key: _frame,
                        child: ColoredBox(
                          color: const Color(0xFF161616),
                          child: liquid
                              ? LiquidVoiceOrb(
                                  levels: levels.stream,
                                  mode: ParticleOrbMode.playing,
                                  motionPreset: AudioMotionPreset.music,
                                  artwork: artwork,
                                )
                              : const SizedBox.expand(),
                        )),
                  )),
        );
    await tester.pumpWidget(surface(liquid: false));
    final empty = await _read(tester, 'empty');
    // Warm and validate the bundled fragment program outside the fake clock.
    await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('assets/beatboss_voice_orb.frag'));
    await tester.runAsync(() async {
      await tester.pumpWidget(surface());
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pump();
    expect(find.bySemanticsLabel('Liquid Voice Orb'), findsOneWidget);
    final resting = await _read(tester, 'rest');
    expect(listEquals(resting, empty), isFalse);
    for (var i = 0; i < 25; i++) {
      levels.add(0.9);
      await tester.pump(const Duration(milliseconds: 16));
    }
    final moving = await _read(tester, 'active');
    expect(listEquals(resting, moving), isFalse);
    await tester.pumpWidget(surface(reduced: true));
    await tester.pump();
    final still = await _read(tester, 'static');
    levels.add(1);
    await tester.pump(const Duration(seconds: 1));
    expect(listEquals(still, await _read(tester, 'static-later')), isTrue);
    final blueCover = ColorScheme.fromSeed(seedColor: const Color(0xFF2450FF));
    await tester.pumpWidget(surface(reduced: true, artwork: blueCover));
    await tester.pump();
    final withCover = await _read(tester, 'blue-cover');
    expect(listEquals(still, withCover), isFalse);
    await tester.pumpWidget(surface(reduced: true));
    await tester.pump();
    expect(listEquals(still, await _read(tester, 'original-preset')), isTrue);
    await tester.pumpWidget(const SizedBox());
    await levels.close();
  });
}
