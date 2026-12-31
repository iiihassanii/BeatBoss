import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/l10n/app_strings.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/local_folder_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/navigation_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/services/stream_cache_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/theme/reference_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/library/library_screen.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart';
import 'package:beatboss/features/player/player_bar.dart';
import 'package:beatboss/features/player/styles/reference_controls.dart';
import 'package:beatboss/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class DemoPlayer extends ChangeNotifier implements AudioPlayerService {
  DemoPlayer({String? cover})
      : currentTrack = Track(
            id: 'demo',
            title: 'Signals After Midnight',
            artist: 'The Lunar Room',
            albumCover: cover,
            duration: 243);

  @override
  final Track currentTrack;
  @override
  final lyrics = [
    for (final (i, text) in [
      'The city holds its breath',
      'A window catches blue',
      'We leave the night on read',
      'Meet me where the streetlights end',
      'Where the city turns to sky',
      'Let the whole world fade to static',
      'Keep the quiet on our side',
      'Then we find our way back home',
    ].indexed)
      LyricLine(timestamp: Duration(seconds: 33 + i * 18), text: text),
  ];
  @override
  final positionNotifier = ValueNotifier(const Duration(seconds: 94));
  @override
  Duration get duration => const Duration(seconds: 243);
  @override
  Duration get effectiveLyricPosition => positionNotifier.value;
  @override
  bool isPlaying = true;
  @override
  bool get isBuffering => false;
  @override
  bool get isFetchingLyrics => false;
  @override
  bool get isPodcastPlaying => false;
  @override
  String? get preferredLyricsAddonId => null;
  @override
  bool shuffleEnabled = false;
  @override
  double volume = .7;
  @override
  int currentLyricIndex = 3;
  @override
  int get sliderValue =>
      (positionNotifier.value.inMilliseconds * 1000 / duration.inMilliseconds)
          .round();
  @override
  LoopMode loopMode = LoopMode.off;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<void> toggleLoop() async {
    loopMode = LoopMode.all;
    notifyListeners();
  }

  @override
  Future<void> togglePlayPause() async {
    isPlaying = !isPlaying;
    notifyListeners();
  }

  @override
  Future<void> previousTrack() async {}
  @override
  Future<void> nextTrack() async {}
  @override
  Future<void> toggleShuffle() async {
    shuffleEnabled = !shuffleEnabled;
    notifyListeners();
  }

  @override
  Future<void> setVolume(double value) async {
    volume = value;
    notifyListeners();
  }

  @override
  Future<void> seekToSlider(int value) async {
    positionNotifier.value = duration * (value / 1000);
  }

  @override
  Future<void> seekToLyric(int index) async {
    currentLyricIndex = index;
    positionNotifier.value = lyrics[index].timestamp;
    notifyListeners();
  }

  @override
  void dispose() {
    positionNotifier.dispose();
    super.dispose();
  }
}

class DemoLibrary extends LocalLibraryService {
  @override
  List<Track> getFavourites() => List.generate(
      18, (i) => Track(id: '$i', title: 'Demo track $i', artist: 'Demo'));
  @override
  List<MusicLibrary> getLibraries() =>
      List.generate(6, (i) => MusicLibrary(id: '$i', name: 'Demo playlist $i'));
  @override
  List<Map<String, dynamic>> getSavedAlbums() =>
      List.generate(4, (i) => {'title': 'Demo album $i'});
}

const _canvasKey = ValueKey('appearance_capture');

Future<void> _capture(WidgetTester tester, String name) async {
  final folder = Platform.environment['BEATBOSS_PREVIEW_DIR'];
  if (folder == null) return;
  await tester.runAsync(() async {
    final boundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(_canvasKey));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$folder/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory hiveDir;
  late SettingsService settings;

  setUpAll(() async {
    hiveDir = await Directory.systemTemp.createTemp('beatboss-ref-test-');
    Hive.init(hiveDir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', 'unused-in-widget-tests');
    settings = SettingsService();
    await settings.init();
    final sdk = Platform.environment['BEATBOSS_FLUTTER_SDK'];
    if (sdk != null) {
      final fontDir = '$sdk/bin/cache/artifacts/material_fonts';
      for (final (family, files) in [
        ('MaterialIcons', ['MaterialIcons-Regular.otf']),
        (
          'Roboto',
          ['Roboto-Regular.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']
        ),
      ]) {
        final loader = FontLoader(family);
        for (final file in files) {
          final bytes = File('$fontDir/$file').readAsBytesSync();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
        }
        await loader.load();
      }
    }
  });
  tearDownAll(() async {
    settings.dispose();
    await Hive.close();
    await hiveDir.delete(recursive: true);
  });

  Future<DemoPlayer> mount(WidgetTester tester, AppUiStyle style, Size size,
      {bool library = false, bool picker = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(() => settings.setUiStyle(style));
    final player =
        DemoPlayer(cover: Platform.environment['BEATBOSS_DEMO_COVER']);
    final localLibrary = DemoLibrary();
    final addon = AddonService(settingsService: settings);
    final cache = StreamCacheService(settingsService: settings);
    final navigation = NavigationService();
    final cover = player.currentTrack.displayImage;
    if (cover.isNotEmpty && !picker) {
      await tester.runAsync(() async {
        final file = FileImage(File(cover));
        for (final provider in <ImageProvider<Object>>[
          file,
          ResizeImage(file, width: 88)
        ]) {
          final done = Completer<void>();
          final stream = provider.resolve(ImageConfiguration.empty);
          final listener = ImageStreamListener((info, _) {
            info.dispose();
            done.complete();
          }, onError: (error, stack) => done.completeError(error, stack));
          stream.addListener(listener);
          try {
            await done.future.timeout(const Duration(seconds: 5));
          } finally {
            stream.removeListener(listener);
          }
        }
      });
    }
    final paintKey = _canvasKey;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ChangeNotifierProvider<LocalLibraryService>.value(value: localLibrary),
        ChangeNotifierProvider<AddonService>.value(value: addon),
        ChangeNotifierProvider<StreamCacheService>.value(value: cache),
        ChangeNotifierProvider<LocalFolderService>.value(
            value: LocalFolderService.instance),
        ChangeNotifierProvider<NavigationService>.value(value: navigation),
      ],
      child: MaterialApp(
        theme: AppTheme.buildDarkTheme(uiStyle: style, fontFamily: 'Roboto')
            .copyWith(platform: TargetPlatform.iOS),
        builder: (context, child) =>
            RepaintBoundary(key: paintKey, child: child!),
        home: picker
            ? const Scaffold(body: SettingsScreen())
            : library
                ? Scaffold(
                    backgroundColor: ReferenceTheme.lavender,
                    body: const Column(children: [
                      Expanded(child: LibraryScreen()),
                      PlayerBar()
                    ]),
                    bottomNavigationBar: OutlineBottomNav(
                        activeIndex: 1,
                        onTap: (_) {},
                        labels: [
                          AppStrings.forCode('en').home,
                          AppStrings.forCode('en').library,
                          AppStrings.forCode('en').settings,
                          AppStrings.forCode('en').search
                        ],
                        bottomInset: 9,
                        background: ReferenceTheme.lavender),
                  )
                : const LyricsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    return player;
  }

  testWidgets('Night Glow portrait keeps timed lyrics and playback controls',
      (tester) async {
    final player =
        await mount(tester, AppUiStyle.nightGlow, const Size(393, 852));
    expect(find.byType(ReferenceLyricsPlayer), findsOneWidget);
    expect(find.text('1:34'), findsOneWidget);
    expect(find.text('Meet me where the streetlights end'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'BeatBoss_Night_Glow_Portrait');
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(player.isPlaying, isFalse);
    await tester.tap(find.text('Where the city turns to sky'));
    await tester.pumpAndSettle();
    expect(player.currentLyricIndex, 4);
  });

  testWidgets('Outline Pop portrait renders with full-screen lyrics control',
      (tester) async {
    await mount(tester, AppUiStyle.outlinePop, const Size(393, 852));
    expect(find.byType(ReferenceCover), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'BeatBoss_Outline_Pop_Portrait');
    await tester.tap(find.byTooltip('Lyrics tools'));
    await tester.pumpAndSettle();
    expect(find.text('Lyrics'), findsOneWidget);
    await tester.tap(find.byTooltip('Lyrics tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Full-screen lyrics'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Exit full-screen lyrics'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsNothing);
  });

  testWidgets('Night Glow rotates into the landscape player', (tester) async {
    await mount(tester, AppUiStyle.nightGlow, const Size(393, 852));
    expect(find.byTooltip('Add to liked songs'), findsNothing);
    tester.view.physicalSize = const Size(852, 393);
    tester.view.padding =
        const FakeViewPadding(left: 46, right: 46, bottom: 20);
    addTearDown(tester.view.resetPadding);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add to liked songs'), findsOneWidget);
    expect(find.byTooltip('Repeat'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'BeatBoss_Night_Glow_Landscape');
  });

  testWidgets('Outline Pop Library fits a landscape phone', (tester) async {
    tester.view.padding =
        const FakeViewPadding(left: 46, right: 46, bottom: 20);
    addTearDown(tester.view.resetPadding);
    await mount(tester, AppUiStyle.outlinePop, const Size(852, 393),
        library: true);
    expect(find.byType(OutlineBottomNav), findsOneWidget);
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Outline Pop landscape lays out the lyrics and transport rail',
      (tester) async {
    await mount(tester, AppUiStyle.outlinePop, const Size(852, 393));
    expect(find.byTooltip('Shuffle'), findsOneWidget);
    expect(find.byTooltip('Repeat'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'BeatBoss_Outline_Pop_Landscape');
  });

  testWidgets(
      'Outline Pop library has actual sections, the mini player and real reorder entry',
      (tester) async {
    await mount(tester, AppUiStyle.outlinePop, const Size(393, 852),
        library: true);
    expect(find.text('6 playlists'), findsOneWidget);
    expect(find.byType(OutlineBottomNav), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, 'BeatBoss_Outline_Pop_Library');
    await tester.tap(find.byTooltip('Reorder'));
    await tester.pumpAndSettle();
    expect(find.byType(ReorderableListView), findsOneWidget);
  });

  testWidgets(
      'Appearance selector lists both new presets alongside the existing styles',
      (tester) async {
    await mount(tester, AppUiStyle.outlinePop, const Size(393, 852),
        picker: true);
    await tester.tap(find.text('Appearance').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('UI Theme'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('preview-outlinePop')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Night Glow').hitTestable(), findsOneWidget);
    expect(find.text('Outline Pop').hitTestable(), findsOneWidget);
    expect(AppUiStyle.values.length, 7);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'reference lyrics fits a compact phone and respects explicit alignment',
      (tester) async {
    await mount(tester, AppUiStyle.outlinePop, const Size(320, 568));
    expect(settings.lyricsCentered, isTrue);
    expect(settings.referenceLyricsCentered, isFalse);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => settings.setLyricsCentered(true));
    await tester.pumpAndSettle();
    expect(settings.referenceLyricsCentered, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('only rotated phones keep the Outline Pop mobile dock', () {
    expect(
        ReferenceTheme.usesPhoneDock(TargetPlatform.iOS, const Size(852, 393)),
        isTrue);
    expect(
        ReferenceTheme.usesPhoneDock(TargetPlatform.iOS, const Size(1180, 820)),
        isFalse);
    expect(
        ReferenceTheme.usesPhoneDock(
            TargetPlatform.macOS, const Size(852, 393)),
        isFalse);
  });

  test('saved preset IDs stay compatible', () async {
    expect(uiStyleFromString('nightGlow'), AppUiStyle.nightGlow);
    expect(uiStyleFromString('outlinePop'), AppUiStyle.outlinePop);
    expect(uiStyleFromString('liquid'), AppUiStyle.liquid);
    expect(uiStyleFromString('invalid'), AppUiStyle.beatboss);
    await settings.setUiStyle(AppUiStyle.nightGlow);
    await settings.reloadFromStorage();
    expect(settings.uiStyle, AppUiStyle.nightGlow);
  });
}
