import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/artwork_palette_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart';
import 'package:beatboss/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

class _Playback extends ChangeNotifier implements AudioPlayerService {
  @override
  final currentTrack =
      Track(id: 'fixture', title: 'Night Signals', artist: 'Studio Demo');
  @override
  final positionNotifier = ValueNotifier(Duration.zero);
  @override
  List<LyricLine> lyrics = [];
  @override
  int currentLyricIndex = -1;
  @override
  bool get isPlaying => false;
  @override
  bool get isFetchingLyrics => false;
  @override
  Duration get effectiveLyricPosition => positionNotifier.value;
  @override
  String? get preferredLyricsAddonId => null;
  int? seeked;
  @override
  Future<void> seekToLyric(int index) async => seeked = index;
  void update(List<LyricLine> value, int active, [int elapsed = 0]) {
    lyrics = value;
    currentLyricIndex = active;
    positionNotifier.value = Duration(milliseconds: elapsed);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void dispose() {
    positionNotifier.dispose();
    super.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late SettingsService settings;
  late AddonService addons;
  late _Playback playback;
  final boundary = GlobalKey();
  LyricLine line(String text,
          {int ms = 0, bool timed = true, List<LyricWord> words = const []}) =>
      LyricLine(
          timestamp: Duration(milliseconds: ms),
          hasTimestamp: timed,
          text: text,
          words: words);
  final lines = [
    line('The city folds into the night'),
    line('I follow every little light', ms: 1000),
    line('Hold me where the echoes go', ms: 2000),
    line('Before the morning finds us', ms: 3200),
    line('Leave a signal in the dark', ms: 4400)
  ];
  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, file) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      ('CupertinoSystemText', 'GoogleSansFlex.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf')
    ]) {
      final data = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(data))))
          .load();
    }
  });
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('beatboss-karaoke-');
    Hive.init(tmp.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/test-not-used.wav');
    settings = SettingsService();
    await settings.init();
    await settings.setUiStyle(AppUiStyle.liquid);
    await settings.setEnableMarquee(false);
    addons = AddonService(settingsService: settings);
    playback = _Playback();
  });
  tearDown(() async {
    playback.dispose();
    addons.dispose();
    settings.dispose();
    await Hive.close();
    await tmp.delete(recursive: true);
  });
  Widget host(Widget body, {bool dark = true, bool reduced = false}) =>
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: addons),
          Provider<ArtworkPaletteService>(
              create: (_) => ArtworkPaletteService()),
          ChangeNotifierProvider<AudioPlayerService>.value(value: playback)
        ],
        child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              theme: dark
                  ? AppTheme.buildDarkTheme(uiStyle: AppUiStyle.liquid)
                  : AppTheme.buildLightTheme(uiStyle: AppUiStyle.liquid),
              debugShowCheckedModeBanner: false,
              home: Builder(
                  builder: (context) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(disableAnimations: reduced),
                      child: Scaffold(body: body))),
            )),
      );
  Future<void> phone(WidgetTester tester, Widget body,
      {bool dark = true, bool reduced = false}) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(body, dark: dark, reduced: reduced));
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final dir = Platform.environment['BEATBOSS_TEST_PREVIEWS'];
    if (dir == null) return;
    await tester.runAsync(() async {
      final image = await (boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage(pixelRatio: 2);
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File('$dir/$name.png').writeAsBytes(data.buffer.asUint8List());
      image.dispose();
    });
  }

  test('explicit zero timestamp is not the same as plain text', () {
    expect(line('Starts immediately').hasTimestamp, isTrue);
    expect(LyricLine(timestamp: Duration.zero, text: 'Plain').hasTimestamp,
        isFalse);
    expect(line('Timed later', ms: 1500).hasWordSync, isFalse);
  });
  testWidgets(
      'karaoke defaults on, uses real line/word timing and leaves plain rows static',
      (t) async {
    expect(settings.karaokeLyrics, isTrue);
    playback.update(lines, 2, 2400);
    await phone(t, const LyricsScreen());
    expect(find.text('Line sync'), findsOneWidget);
    expect(find.text('Hold me where the echoes go'), findsOneWidget);
    await capture(t, 'BeatBoss-Karaoke-Real-Line');
    final wordLine =
        line('Hold me where the echoes go', ms: 2000, words: const [
      LyricWord(
          start: Duration(milliseconds: 2000),
          end: Duration(milliseconds: 2450),
          text: 'Hold me '),
      LyricWord(
          start: Duration(milliseconds: 2450),
          end: Duration(milliseconds: 2800),
          text: 'where the '),
      LyricWord(
          start: Duration(milliseconds: 2800),
          end: Duration(milliseconds: 3200),
          text: 'echoes go')
    ]);
    playback
        .update([lines[0], lines[1], wordLine, lines[3], lines[4]], 2, 2670);
    await t.pumpAndSettle();
    expect(find.text('Word sync'), findsOneWidget);
    expect(find.text('Hold me '), findsOneWidget);
    expect(find.byType(ShaderMask), findsWidgets);
    await capture(t, 'BeatBoss-Karaoke-Real-Word');
    final plain = lines.map((l) => line(l.text, timed: false)).toList();
    playback.update(plain, 2, 2670);
    await t.pumpAndSettle();
    expect(find.text('Plain lyrics'), findsOneWidget);
    await t.tap(find.text(plain[2].text));
    expect(playback.seeked, isNull);
    await t.runAsync(() => settings.setKaraokeLyrics(false));
    await t.pumpAndSettle();
    expect(settings.karaokeLyrics, isFalse);
    expect(find.text('Plain lyrics'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'Lyrics sheet uses its original snap stops and reopens full height',
      (t) async {
    playback.update(lines, 2, 2400);
    await t.runAsync(() async {
      await settings.setTheme('light');
      // Users upgrading can still have an old saved free-drag position.
      await Hive.box('beatboss_settings').put('lyrics_sheet_height', .57);
    });
    await phone(t, Builder(builder: (context) {
      return Center(
          child: FilledButton(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const LyricsScreen(),
        ),
        child: const Text('Open Lyrics'),
      ));
    }), dark: false);
    final sheet = find.byType(DraggableScrollableSheet);
    final lyrics = find.byType(LyricsList);
    await t.tap(find.text('Open Lyrics'));
    await t.pumpAndSettle();
    final config = t.widget<DraggableScrollableSheet>(sheet);
    expect(config.initialChildSize, 1);
    expect(config.snap, isTrue);
    expect(config.snapSizes, const [.7, 1.0]);
    expect(config.shouldCloseOnMinExtent, isTrue);
    expect(find.text('Line sync'), findsOneWidget);
    final full = t.getTopLeft(lyrics).dy;
    await capture(t, 'BeatBoss-Lyrics-Opened-Full');
    await t.timedDrag(
        lyrics, const Offset(0, 240), const Duration(milliseconds: 1000));
    await t.pumpAndSettle();
    expect(t.getTopLeft(lyrics).dy - full, closeTo(844 * .30, 2));
    await capture(t, 'BeatBoss-Lyrics-Original-Snap');
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(sheet, findsNothing);
    await t.tap(find.text('Open Lyrics'));
    await t.pumpAndSettle();
    expect(t.getTopLeft(lyrics).dy, full);
    await t.timedDrag(
        lyrics, const Offset(0, 510), const Duration(milliseconds: 1000));
    await t.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(Hive.box('beatboss_settings').get('lyrics_sheet_height'), .57);
  });
  testWidgets('Settings keeps the Karaoke Lyrics toggle in custom futures',
      (t) async {
    await phone(
        t,
        const SingleChildScrollView(
            child: CustomFuturesSettingsSection(showIosFeatures: false)));
    // The section is titled "Visualizer & artwork" since the settings restyle.
    expect(find.text('Visualizer & artwork'), findsOneWidget);
    expect(find.text('Karaoke Lyrics'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
