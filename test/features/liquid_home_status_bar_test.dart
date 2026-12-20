import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/recommendations/resolved_shelf.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/theme/liquid_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/home/home_controller.dart';
import 'package:beatboss/features/home/styles/liquid_home.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Home extends ChangeNotifier implements HomeController {
  @override
  final charts = _Shelf();
  @override
  bool get personal => false;
  @override
  bool get sourceEnabled => false;
  @override
  bool get loading => false;
  @override
  bool get hasAnyContent => true;
  @override
  List<Never> get catalogTracks => [];
  @override
  List<Never> get catalogAlbums => [];
  @override
  List<Never> get catalogPlaylists => [];
  @override
  void dispose() {
    charts.dispose();
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shelf extends ChangeNotifier implements ResolvedShelf {
  @override
  List<ShelfItem> get items => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Player extends ChangeNotifier implements AudioPlayerService {
  _Player(this.currentTrack);
  @override
  final Track currentTrack;
  @override
  bool get isPlaying => true;
  @override
  bool get isBuffering => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  late AddonService addons;
  late LocalLibraryService local;
  late _Home home;
  const safeTop = 52.0;

  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, file) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      ('CupertinoSystemText', 'GoogleSansFlex.ttf'),
      ('CupertinoSystemDisplay', 'GoogleSansFlex.ttf'),
      ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final bytes = await File('$fonts/$file').readAsBytes();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-system-bar-');
    Hive.init(dir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-test.wav');
    settings = SettingsService();
    await settings.init();
    await settings.setUiStyle(AppUiStyle.liquid);
    await settings.setTheme('light');
    addons = AddonService(settingsService: settings);
    local = LocalLibraryService();
    home = _Home();
  });

  tearDown(() async {
    home.dispose();
    addons.dispose();
    local.dispose();
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  testWidgets(
      'art continues across the iOS status-bar boundary while Home controls stay below it',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final art = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder);
      const box = Rect.fromLTWH(0, 0, 256, 256);
      c.drawRect(
          box,
          Paint()
            ..shader = const LinearGradient(colors: [
              Color(0xFF0077B6),
              Color(0xFFEBA758),
            ]).createShader(box));
      c.drawCircle(
          const Offset(175, 92), 46, Paint()..color = const Color(0xFFFFD36F));
      final picture = recorder.endRecording();
      final image = await picture.toImage(256, 256);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      picture.dispose();
      return File('${dir.path}/album.png')
          .writeAsBytes(bytes.buffer.asUint8List());
    }))!;
    final track = Track(
        id: 'status-fixture',
        title: 'Warm Current',
        artist: 'Demo Artist',
        albumCover: art.path);
    final player = _Player(track);
    addTearDown(player.dispose);
    final cap = GlobalKey();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final imageContext = tester.element(find.byType(SizedBox).last);
    await tester.runAsync(() async {
      await precacheImage(ResizeImage.resizeIfNeeded(96, null, FileImage(art)),
              imageContext)
          .timeout(const Duration(seconds: 4));
      await precacheImage(FileImage(art), imageContext)
          .timeout(const Duration(seconds: 4));
      final heroWidth =
          (72 * MediaQuery.devicePixelRatioOf(imageContext)).round();
      await precacheImage(
              ResizeImage.resizeIfNeeded(heroWidth, null, FileImage(art)),
              imageContext)
          .timeout(const Duration(seconds: 4));
    });
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: addons),
        ChangeNotifierProvider.value(value: local),
        ChangeNotifierProvider<AudioPlayerService>.value(value: player),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildLightTheme(uiStyle: AppUiStyle.liquid),
        home: Builder(
            builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      padding: const EdgeInsets.only(top: safeTop),
                      viewPadding: const EdgeInsets.only(top: safeTop)),
                  child: RepaintBoundary(
                      key: cap,
                      child: Scaffold(
                        backgroundColor:
                            LiquidGlassTheme.scaffoldBackground(false),
                        body: Stack(children: [
                          Positioned.fill(
                              child: LiquidHomeView(
                                  controller: home, recent: [track])),
                          // Simulated status glyphs for the preview. The real glyphs are iOS UI.
                          const Positioned(
                              left: 26,
                              right: 24,
                              top: 16,
                              child: IgnorePointer(
                                child: Row(children: [
                                  Text('9:29',
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700)),
                                  Spacer(),
                                  Icon(
                                      CupertinoIcons
                                          .antenna_radiowaves_left_right,
                                      size: 16),
                                  SizedBox(width: 5),
                                  Icon(CupertinoIcons.wifi, size: 16),
                                  SizedBox(width: 5),
                                  Icon(CupertinoIcons.battery_100, size: 22),
                                ]),
                              )),
                        ]),
                      )),
                )),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Home')).dy, greaterThan(safeTop));
    final artwork = find.byType(ShaderMask).first;
    expect(tester.getTopLeft(artwork).dy, 0);
    expect(tester.getRect(find.byType(CustomScrollView)).top, safeTop);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          cap.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2);
      try {
        final data =
            (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        List<int> rgb(int x, int y) {
          final i = (y * img.width + x) * 4;
          return [data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2)];
        }

        final above = rgb(24, 103);
        final below = rgb(24, 104);
        expect(above, isNot([240, 243, 248]),
            reason: 'Art must tint the safe inset');
        expect([for (var i = 0; i < 3; i++) (above[i] - below[i]).abs()],
            everyElement(lessThan(4)),
            reason: 'No color step at the bottom of the status bar');
        final output = Platform.environment['BEATBOSS_TEST_PREVIEWS'];
        if (output != null) {
          final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
          await File('$output/BeatBoss-Home-Status-Bar.png')
              .writeAsBytes(png.buffer.asUint8List());
        }
      } finally {
        img.dispose();
      }
    });
  });
}
