import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/home_layout.dart';
import 'package:beatboss/core/models/mini_player_design.dart';
import 'package:beatboss/core/models/addon_models.dart' show StreamQualityTier;
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/recommendations/rec_models.dart';
import 'package:beatboss/core/recommendations/recommendation_provider.dart';
import 'package:beatboss/core/recommendations/recommendation_service.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/last_fm_service.dart';
import 'package:beatboss/core/services/listenbrainz_service.dart';
import 'package:beatboss/core/services/artwork_palette_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/history_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/mpv_kit_bridge.dart' show PcmFrame;
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/services/update_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/home/home_screen.dart';
import 'package:beatboss/features/player/player_bar.dart';
import 'package:beatboss/core/models/player_design.dart';
import 'package:beatboss/features/player/styles/design_player.dart';
import 'package:beatboss/features/settings/cover_choices.dart';
import 'package:beatboss/features/settings/lyrics_appearance_page.dart';
import 'package:beatboss/features/settings/motion_page.dart';
import 'package:beatboss/features/settings/settings_screen.dart';
import 'package:beatboss/core/models/lyrics_text_style.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart';
import 'package:beatboss/features/settings/performance_page.dart';
import 'package:beatboss/features/settings/style_reset_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Player extends ChangeNotifier implements AudioPlayerService {
  _Player(this.currentTrack);

  @override
  Track? currentTrack;
  @override
  final positionNotifier = ValueNotifier(const Duration(seconds: 102));
  @override
  Duration get position => const Duration(seconds: 102);
  @override
  Duration get duration => const Duration(seconds: 240);
  @override
  Stream<PcmFrame> pcmStream = const Stream.empty();
  @override
  List<LyricLine> lyrics = [];
  @override
  int currentLyricIndex = -1;
  @override
  bool get isPlaying => currentTrack != null;
  @override
  bool get isBuffering => false;
  @override
  int get sliderValue => 425;
  @override
  int get bufferedSliderValue => 600;
  @override
  List<LyricLine> get lyricsList => const [];
  @override
  bool get isFetchingLyrics => false;
  @override
  Future<void> seekToLyric(int index) async {}
  @override
  bool get isPodcastPlaying => false;
  @override
  String? get currentResolvedAddonTrackId => null;
  @override
  String? get currentProviderAddonId => null;
  @override
  String? get providerAddonName => null;
  @override
  String? get qualityLabel => null;
  @override
  String? get qualityDetail => null;
  @override
  StreamQualityTier? get qualityTier => null;
  @override
  Track? get radioSeed => null;
  @override
  Duration? get sleepTimerRemaining => null;
  @override
  bool get sleepAfterCurrentTrack => false;
  @override
  bool get isSleepTimerActive => false;
  @override
  void startSleepTimer(Duration duration) {}
  @override
  bool get shuffleEnabled => false;
  @override
  LoopMode get loopMode => LoopMode.off;
  @override
  Future<void> seekToSlider(int value) async {}
  @override
  Future<void> seekTo(Duration position) async {}
  @override
  Future<void> togglePlayPause() async {}
  @override
  Future<void> nextTrack() async {}
  @override
  Future<void> previousTrack() async {}
  @override
  Future<void> toggleShuffle() async {}
  @override
  Future<void> toggleLoop() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A provider that answers nothing, so the Home fixture never waits on a
/// network call and the sections it feeds simply stay empty.
class _QuietProvider implements RecommendationProvider {
  @override
  String get id => 'fixture';
  @override
  String get displayName => 'Fixture';
  @override
  Set<RecCapability> get capabilities => const {};
  @override
  bool get needsLogin => false;
  @override
  bool get isLoggedIn => true;
  @override
  Future<List<RecTrack>> station(StationKind kind) async => const [];
  @override
  Future<List<RecTrack>> similarTracks(String artist, String title,
          {int limit = 50}) async =>
      const [];
  @override
  Future<List<RecArtist>> similarArtists(String artist, {int limit = 20}) async =>
      const [];
  @override
  Future<List<RecTrack>> artistTopTracks(String artist,
          {int limit = 30, int page = 1}) async =>
      const [];
  @override
  Future<List<RecArtist>> userTopArtists(
          {String period = '3month', int limit = 10}) async =>
      const [];
  @override
  Future<List<RecTrack>> tagTopTracks(String tag,
          {int limit = 30, int page = 1}) async =>
      const [];
  @override
  Future<List<RecTrack>> chartTopTracks({int limit = 50, int page = 1}) async =>
      const [];
}

class _Library extends LocalLibraryService {
  final liked = <String>{};
  @override
  List<MusicLibrary> getLibraries() => [
        MusicLibrary(id: 'fixture', name: 'Road music', trackCount: 12),
        MusicLibrary(id: 'fixture2', name: 'Late night', trackCount: 8),
      ];
  @override
  bool isFavourite(String trackId) => liked.contains(trackId);
}

/// Screenshots of the redesign surfaces, rendered from the production widgets.
///
/// `BEATBOSS_TEST_FONTS` must point at a directory holding the app fonts plus
/// `MaterialIcons-Regular.otf` and `CupertinoIcons.ttf`, otherwise every glyph
/// renders as a box. `BEATBOSS_TEST_PREVIEWS` is where the PNGs land.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const identities = [
    (AppUiStyle.amoledBlack, 'amoled'),
    (AppUiStyle.monochrome, 'monochrome'),
    (AppUiStyle.retroAnalog, 'retro'),
    (AppUiStyle.cyberpunk, 'cyberpunk'),
    (AppUiStyle.softTouch, 'soft-touch'),
    (AppUiStyle.soft3d, 'soft-3d'),
  ];

  late Directory dir;
  late SettingsService settings;
  late _Library local;
  late HistoryService history;
  late AddonService addons;
  late DownloadManagerService downloads;
  late UpdateService updates;
  late RecommendationService recs;
  late LastFmService lastFm;
  late ListenBrainzService listenBrainz;
  late _Player player;
  final song = Track(
    id: 'preview',
    title: 'Night Signals',
    artist: 'Studio Demo',
  );
  final boundary = GlobalKey();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, name) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      ('CupertinoSystemText', 'GoogleSansFlex.ttf'),
      ('CupertinoSystemDisplay', 'GoogleSansFlex.ttf'),
      ('Roboto', 'GoogleSansFlex.ttf'),
      ('PlexArabic', 'PlexArabic-Regular.ttf'),
      ('SpaceMono', 'SpaceMono-Regular.ttf'),
      ('LexendDeca', 'LexendDeca-Regular.ttf'),
      ('Manrope', 'Manrope-Variable.ttf'),
      ('Fraunces', 'Fraunces-Variable.ttf'),
      ('Inter', 'InterVariable.ttf'),
      ('NotoNaskhArabic', 'NotoNaskhArabic-Variable.ttf'),
      ('broken', 'broken.ttf'),
      ('broken_filled', 'broken_filled.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf'),
    ]) {
      final file = File('$fonts/$name');
      if (!file.existsSync()) continue;
      final bytes = await file.readAsBytes();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-shots-');
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        switch (call.method) {
          case 'getTemporaryDirectory':
          case 'getApplicationSupportDirectory':
            return dir.path;
          default:
            throw MissingPluginException(call.method);
        }
      },
    );
    Hive.init(dir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-test.wav');
    settings = SettingsService();
    await settings.init();
    await settings.setEnableMarquee(false);
    // Pin one loaded family so a theme that resolves a missing family does not
    // render its titles as fallback boxes in the harness.
    await settings.setFontFamily('Google Sans Flex');
    local = _Library();
    history = HistoryService();
    addons = AddonService(settingsService: settings);
    downloads = DownloadManagerService(settingsService: settings);
    updates = UpdateService(settings);
    player = _Player(song);
    recs = RecommendationService(
        settings: settings,
        addons: addons,
        providers: [_QuietProvider()]);
    lastFm = LastFmService();
    listenBrainz = ListenBrainzService();
  });

  tearDown(() async {
    player.positionNotifier.dispose();
    player.dispose();
    downloads.dispose();
    addons.dispose();
    updates.dispose();
    recs.dispose();
    lastFm.dispose();
    listenBrainz.dispose();
    local.dispose();
    history.dispose();
    settings.dispose();
    await Hive.close();
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), null);
    await dir.delete(recursive: true);
  });

  Future<void> phone(WidgetTester tester, Widget body,
      {Size size = const Size(390, 844)}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    });
    await tester.binding.setSurfaceSize(size);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        Provider<ArtworkPaletteService>(create: (_) => ArtworkPaletteService()),
        ChangeNotifierProvider<LocalLibraryService>.value(value: local),
        ChangeNotifierProvider<HistoryService>.value(value: history),
        ChangeNotifierProvider.value(value: addons),
        ChangeNotifierProvider.value(value: downloads),
        ChangeNotifierProvider.value(value: updates),
        ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ChangeNotifierProvider<RecommendationService>.value(value: recs),
        ChangeNotifierProvider<LastFmService>.value(value: lastFm),
        ChangeNotifierProvider<ListenBrainzService>.value(value: listenBrainz),
      ],
      child: Consumer<SettingsService>(
        builder: (context, s, _) => RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: s.isDarkMode
                  ? AppTheme.buildDarkTheme(
                      uiStyle: s.uiStyle, fontFamily: s.fontFamily)
                  : AppTheme.buildLightTheme(
                      uiStyle: s.uiStyle, fontFamily: s.fontFamily),
              // A page that brings its own Scaffold keeps its own app bar; a
              // bare widget (the hub is a body) gets one wrapped around it.
              home: body is Scaffold ? body : Scaffold(body: SafeArea(child: body)),
            )),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final output = Platform.environment['BEATBOSS_TEST_PREVIEWS'];
    if (output == null) return;
    await tester.runAsync(() async {
      final object =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await object.toImage(pixelRatio: 2);
      try {
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await Directory(output).create(recursive: true);
        await File('$output/$name.png').writeAsBytes(data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    });
  }

  for (final (style, name) in identities) {
    testWidgets('settings hub $name', (tester) async {
      await tester.runAsync(() async {
        await settings.setUiStyle(style);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await phone(tester, const SettingsScreen());
      await capture(tester, 'hub-$name');
    });
  }

  testWidgets('settings pages amoled', (tester) async {
    await tester.runAsync(() async {
      await settings.setUiStyle(AppUiStyle.amoledBlack);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await phone(tester, const LyricsAppearancePage());
    await capture(tester, 'page-lyrics-amoled');
    await tester.pumpWidget(const SizedBox());
    await phone(tester, const MotionPage(themeName: 'AMOLED Black'));
    await capture(tester, 'page-motion-amoled');
    await tester.pumpWidget(const SizedBox());
    await phone(tester, const StyleResetPage());
    await capture(tester, 'page-reset-amoled');
    await tester.pumpWidget(const SizedBox());
    await phone(tester, const PerformancePage());
    await capture(tester, 'page-performance-amoled');
  });

  // One render per lyric text style: the real Lyrics appearance page with that
  // style already chosen, on the identity that opens with it, so the sample and
  // the row's value both show the choice. Plus one shot of the picker, where all
  // six are visible at once in their own typefaces.
  for (final (theme, name, text) in [
    (AppUiStyle.amoledBlack, 'plain', LyricsTextStyle.plain),
    (AppUiStyle.mornye, 'editorial', LyricsTextStyle.editorial),
    (AppUiStyle.liquid, 'karaoke', LyricsTextStyle.karaoke),
    (AppUiStyle.cyberpunk, 'mono', LyricsTextStyle.mono),
    (AppUiStyle.retroAnalog, 'sleeve', LyricsTextStyle.sleeve),
    (AppUiStyle.amoledBlack, 'large', LyricsTextStyle.large),
  ]) {
    testWidgets('lyric style $name', (tester) async {
      await tester.runAsync(() async {
        await settings.setUiStyle(theme);
        await settings.setLyricsTextStyle(text);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await phone(tester, const LyricsAppearancePage());
      await tester.pump(const Duration(milliseconds: 400));
      await capture(tester, 'lyrics-style-$name');
    });
  }

  testWidgets('cover radius dialog', (tester) async {
    await tester.runAsync(() async {
      await settings.setUiStyle(AppUiStyle.amoledBlack);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await phone(
        tester,
        Builder(
            builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => CoverChoices.edit(context, settings),
                      child: const Text('open'),
                    ),
                  ),
                )));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capture(tester, 'dialog-cover-radius');
  });

  testWidgets('lyric style picker', (tester) async {
    await tester.runAsync(() async {
      await settings.setUiStyle(AppUiStyle.amoledBlack);
      await settings.setLyricsTextStyle(LyricsTextStyle.plain);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await phone(tester, const LyricsAppearancePage());
    await tester.tap(find.byKey(const ValueKey('lyrics-text-style')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await capture(tester, 'lyrics-style-picker');
  });

  for (final (style, name) in identities) {
    testWidgets('home $name', (tester) async {
      await tester.runAsync(() async {
        await settings.setUiStyle(style);
        await settings.setHomeLayout(HomeLayout.theme,
            sections:
                'picks,playlists,recent,downloads,-charts,-mixes,-related,-catalog,-tags');
        for (var i = 0; i < 4; i++) {
          await history.addPlayed(Track(
              id: 'sample-$i',
              title: ['Night Signals', 'First Light', 'After Rain', 'North'][i],
              artist: ['Studio Demo', 'Horizon', 'River', 'Studio Demo'][i]));
        }
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await phone(tester, const HomeScreen());
      await tester.pump(const Duration(milliseconds: 600));
      await capture(tester, 'home-$name');
    });
  }

  // Now Playing as the shared design player, rendered directly rather than in
  // its sheet: a modal route's animations never settle in a render harness.
  for (final (style, name, design) in [
    (AppUiStyle.amoledBlack, 'amoled', PlayerDesign.classicSquare),
    (AppUiStyle.cyberpunk, 'cyberpunk', PlayerDesign.vinyl),
    (AppUiStyle.soft3d, 'soft-3d', PlayerDesign.lyricsFocus),
    (AppUiStyle.monochrome, 'monochrome', PlayerDesign.cassette),
    (AppUiStyle.retroAnalog, 'retro', PlayerDesign.reflect),
    (AppUiStyle.softTouch, 'soft-touch', PlayerDesign.visualizer),
  ]) {
    testWidgets('now playing $name', (tester) async {
      await tester.runAsync(() async {
        await settings.setUiStyle(style);
        await settings.setPlayerDesign(design);
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await phone(tester,
          const DesignNowPlaying(topInset: 0, bottomInset: 0));
      await capture(tester, 'now-playing-$name');
    });
  }

  for (final (style, name) in identities) {
    testWidgets('mini player $name', (tester) async {
      await tester.runAsync(() async {
        await settings.setUiStyle(style);
        await settings.setMiniDesign(MiniPlayerDesign.floating);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      // A bar-sized surface, so the shot is the bar and not 700pt of empty
      // background above it.
      await phone(tester,
          const Align(alignment: Alignment.bottomCenter, child: PlayerBar()),
          size: const Size(390, 128));
      await capture(tester, 'mini-$name');
    });
  }
}
