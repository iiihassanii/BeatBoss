import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/player/widgets/particle_orb_visualizer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waveforms_audio/waveforms_audio.dart';

const _captureKey = ValueKey('visualizer-preview');

Future<Uint8List> _capture(WidgetTester tester, String name) async {
  return (await tester.runAsync(() async {
    final layer = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_captureKey),
    );
    final image = await layer.toImage(pixelRatio: 1);
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final bytes = data.buffer.asUint8List();
      final output = Platform.environment['BEATBOSS_VISUALIZER_PREVIEW_DIR'];
      if (output != null) await File('$output/$name.png').writeAsBytes(bytes);
      return bytes;
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'the menu shows the eleven favorite styles first without removing the alternatives',
      () {
    expect(
        VisualizerBackdropStyle.menuOrder
            .skip(1)
            .take(11)
            .map((style) => style.label),
        [
          'Mesh',
          'Grain',
          'Grain: Sunset',
          'Grain: Pastel',
          'Mesh: Aurora',
          'Mesh: Citrus',
          'Warp',
          'Voronoi',
          'Swirl',
          'Radial',
          'Neuro',
        ]);
    expect(VisualizerBackdropStyle.menuOrder.length, 28);
    expect(
        VisualizerBackdropStyle.fromId('waves'), VisualizerBackdropStyle.waves);
  });

  test('visualizer settings persist independently and restore the prior style',
      () async {
    final dir =
        await Directory.systemTemp.createTemp('beatboss-visualizer-prefs');
    Hive.init(dir.path);
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-for-this-test.wav');
    final settings = SettingsService();
    await settings.init();
    await settings.setVisualizerStyle('wave');
    await settings.setUseParticleOrb(true);
    await settings.setVisualizerArtworkGradient(false);
    expect(settings.visualizerCoverPalette, isTrue);
    expect(settings.liquidVoiceOrbCoverPalette, isTrue);
    await settings.setVisualizerCoverPalette(false);
    await settings.setVisualizerColorStrength(0.95);
    await settings
        .setVisualizerBackdropStyle(VisualizerBackdropStyle.warp.name);
    expect(settings.visualizerStyle, 'particleOrb');
    expect(settings.visualizerArtworkGradient, isFalse);
    expect(settings.animatedCoverArt, isTrue);
    settings.dispose();
    await Hive.close();

    final reopened = SettingsService();
    await reopened.init();
    expect(reopened.useParticleOrb, isTrue);
    expect(reopened.visualizerArtworkGradient, isFalse);
    expect(reopened.visualizerColorStrength, 0.95);
    expect(reopened.visualizerCoverPalette, isFalse);
    expect(reopened.liquidVoiceOrbCoverPalette, isTrue);
    await reopened.setLiquidVoiceOrbCoverPalette(false);
    await reopened.setVisualizerCoverPalette(true);
    expect(reopened.liquidVoiceOrbCoverPalette, isFalse);
    expect(VisualizerBackdropStyle.fromId(reopened.visualizerBackdropStyle),
        VisualizerBackdropStyle.warp);
    expect(VisualizerBackdropStyle.fromId('missing'),
        VisualizerBackdropStyle.cover);
    await reopened.setUseParticleOrb(false);
    expect(reopened.visualizerStyle, 'wave');
    expect(reopened.visualizerArtworkGradient, isFalse);
    expect(reopened.animatedCoverArt, isTrue);
    await reopened.selectVisualizerBackdrop('grain');
    expect(reopened.visualizerArtworkGradient, isTrue);
    expect(reopened.visualizerBackdropStyle, 'grain');
    expect(reopened.visualizerStyle, 'wave');
    reopened.dispose();
  });

  test('orb measures PCM amplitude without cancelling opposite stereo phases',
      () {
    expect(particleOrbLevel([], 2), 0);
    expect(particleOrbLevel([0, 0, 0, 0], 2), 0);
    expect(particleOrbLevel([double.nan, double.infinity], 2), 0);
    expect(particleOrbLevel([1, -1], 0), 0);
    expect(particleOrbLevel([1, -1], 2), 1);
    final quiet = particleOrbLevel([0.04, -0.04], 2);
    expect(quiet, greaterThan(0));
    expect(particleOrbLevel([0.35, -0.35], 2), greaterThan(quiet));
    expect(particleOrbLevel([1, -1, ...List.filled(3072, 0.0)], 2), 0);
  });

  testWidgets('all 28 backdrop looks render and static presets stay still',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 620));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final palette = ColorScheme.fromSeed(seedColor: const Color(0xFF594BD0));
    final images = <Uint8List>[];
    for (final style in VisualizerBackdropStyle.menuOrder) {
      await tester.pumpWidget(MaterialApp(
          home: RepaintBoundary(
        key: _captureKey,
        child: VisualizerArtworkBackdrop(
            scheme: palette, style: style, coverColors: false),
      )));
      await tester.pump(const Duration(milliseconds: 700));
      final frame = await _capture(tester, 'backdrop-${style.name}');
      expect(images.any((image) => listEquals(image, frame)), isFalse,
          reason: style.name);
      images.add(frame);
      await tester.pump(const Duration(seconds: 3));
      final next = await _capture(tester, 'backdrop-next-${style.name}');
      expect(listEquals(frame, next), style.stationary, reason: style.name);
      expect(tester.takeException(), isNull, reason: style.name);
    }
    expect(images.length, 28);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reacts to music, buffers, and respects reduced motion',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final stream = StreamController<double>.broadcast();
    final palette = ColorScheme.fromSeed(
      seedColor: const Color(0xFF5F58E8),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF7495FF),
      secondary: const Color(0xFF38CFBB),
      tertiary: const Color(0xFFDE6BCF),
    );

    Widget preview(ParticleOrbMode mode,
        {bool reduced = false, ColorScheme? scheme}) {
      final colors = scheme ?? palette;
      return MaterialApp(
        theme: ThemeData(colorScheme: colors),
        home: Builder(builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: RepaintBoundary(
              key: _captureKey,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VisualizerArtworkBackdrop(scheme: colors),
                  ParticleOrbVisualizer(
                    levels: stream.stream,
                    mode: mode,
                    motionPreset: AudioMotionPreset.music,
                    colors: [colors.primary, colors.secondary],
                  ),
                ],
              ),
            ),
          );
        }),
      );
    }

    await tester.pumpWidget(preview(ParticleOrbMode.playing));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.bySemanticsLabel('Particle Orb, playing'), findsOneWidget);
    final resting = await _capture(tester, 'beatboss-orb-rest');
    for (var frame = 0; frame < 48; frame++) {
      stream.add(particleOrbLevel([0.50, -0.43, 0.61, -0.62], 2));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final playing = await _capture(tester, 'beatboss-orb-playing');
    expect(listEquals(resting, playing), isFalse);

    await tester.pumpWidget(preview(ParticleOrbMode.buffering));
    for (var frame = 0; frame < 50; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.bySemanticsLabel('Particle Orb, buffering'), findsOneWidget);
    final buffering = await _capture(tester, 'beatboss-orb-buffering');
    expect(listEquals(playing, buffering), isFalse);

    await tester.pumpWidget(preview(ParticleOrbMode.playing, reduced: true));
    await tester.pump(const Duration(milliseconds: 32));
    final still = await _capture(tester, 'beatboss-orb-reduced-motion');
    stream.add(1);
    await tester.pump(const Duration(seconds: 1));
    final stillAfterPcm = await _capture(tester, 'beatboss-orb-reduced-after');
    expect(listEquals(still, stillAfterPcm), isTrue);

    final nextCover = palette.copyWith(
      primary: const Color(0xFFE66C57),
      secondary: const Color(0xFFCA9447),
      tertiary: const Color(0xFFC84676),
    );
    await tester.pumpWidget(
        preview(ParticleOrbMode.playing, reduced: true, scheme: nextCover));
    await tester.pump(const Duration(milliseconds: 17));
    final nextPalette = await _capture(tester, 'beatboss-orb-next-cover');
    expect(listEquals(still, nextPalette), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await stream.close();
  });
}
