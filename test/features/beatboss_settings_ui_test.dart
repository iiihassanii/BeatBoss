import 'package:beatboss/core/models/home_layout.dart';
import 'package:beatboss/features/settings/home_layout_picker.dart';
import 'package:beatboss/core/models/start_page.dart';
import 'package:beatboss/features/settings/start_page_picker.dart';
import 'package:beatboss/core/models/addon_models.dart' show StreamQualityTier;
import 'package:beatboss/core/models/player_controls.dart';
import 'package:beatboss/features/settings/player_controls_page.dart';
import 'package:beatboss/features/player/widgets/player_shortcuts.dart';
import 'package:beatboss/core/models/mini_player_design.dart';
import 'package:beatboss/features/player/player_bar.dart' show PlayerBar;
import 'package:beatboss/features/player/widgets/mini_strip.dart';
import 'package:beatboss/features/settings/mini_player_picker.dart';
import 'package:beatboss/features/player/widgets/focus_panel.dart';
import 'package:beatboss/features/player/widgets/audio_visualizer_layer.dart';
import 'package:beatboss/features/player/widgets/player_sleeve.dart';
import 'package:beatboss/features/player/player_seekbar.dart';
import 'package:beatboss/features/settings/seekbar_choices.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/models/player_design.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/artwork_palette_service.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/mpv_kit_bridge.dart' show PcmFrame;
import 'package:beatboss/core/services/history_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/services/update_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/theme/liquid_theme.dart';
import 'package:beatboss/core/utils/beatboss_haptics.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/player/styles/liquid_players.dart';
import 'package:beatboss/features/player/widgets/sleep_timer_sheet.dart';
import 'package:beatboss/features/player/visualizer_screen.dart';
import 'package:beatboss/features/player/widgets/actual_shader_backdrop.dart';
import 'package:beatboss/features/player/widgets/particle_orb_visualizer.dart';
import 'package:beatboss/features/player/widgets/reflect_appearance.dart';
import 'package:beatboss/features/player/widgets/artwork_swipe_deck.dart';
import 'package:beatboss/features/player/widgets/mini_player_vinyl.dart';
import 'package:beatboss/features/player/widgets/now_playing_cover_reveal.dart';
import 'package:beatboss/features/settings/settings_screen.dart';
import 'package:beatboss/features/settings/appearance_gallery.dart';
import 'package:beatboss/features/search/search_screen.dart';
import 'package:beatboss/features/settings/lyrics_appearance_page.dart';
import 'package:beatboss/features/settings/player_design_settings.dart';
import 'package:beatboss/features/settings/settings_track_preview.dart';
import 'package:beatboss/features/settings/vinyl_design_preview.dart';
import 'package:beatboss/features/player/widgets/now_playing_vinyl.dart';
import 'package:beatboss/features/settings/app_icon_picker.dart';
import 'package:beatboss/features/shared/track_list_tile.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/painting.dart' show debugDisableShadows;
import 'package:flutter/rendering.dart';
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
  Duration get duration => const Duration(seconds: 240);
  @override
  Stream<PcmFrame> pcmStream = const Stream.empty();
  @override
  List<LyricLine> lyrics = [];
  @override
  int currentLyricIndex = -1;
  @override
  bool isFetchingLyrics = false;
  int? lyricSeek;
  @override
  Future<void> seekToLyric(int index) async { lyricSeek = index; }
  @override
  int get sliderValue => 425;
  @override
  int get bufferedSliderValue => 600;
  @override
  Future<void> seekToSlider(int value) async {}
  bool? _playing;
  bool _buffering = false;
  @override
  bool get isPlaying => _playing ?? currentTrack != null;
  @override
  bool get isBuffering => _buffering;
  void updateTransport({required bool playing, bool buffering = false}) {
    _playing = playing;
    _buffering = buffering;
    notifyListeners();
  }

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
  bool get shuffleEnabled => false;
  @override
  LoopMode get loopMode => LoopMode.off;
  @override
  Track? get radioSeed => null;
  Duration? timerRequest;
  @override
  Duration? get sleepTimerRemaining => timerRequest;
  @override
  bool get sleepAfterCurrentTrack => false;
  @override
  bool get isSleepTimerActive => timerRequest != null;
  @override
  void startSleepTimer(Duration duration) => timerRequest = duration;

  int playPresses = 0;
  int nextPresses = 0;
  int previousPresses = 0;
  @override
  Future<void> togglePlayPause() async {
    playPresses++;
  }

  @override
  Future<void> nextTrack() async {
    nextPresses++;
  }

  @override
  Future<void> previousTrack() async {
    previousPresses++;
  }

  @override
  Future<void> toggleShuffle() async {}
  @override
  Future<void> toggleLoop() async {}
  @override
  Future<void> seekTo(Duration position) async {
    positionNotifier.value = position;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Library extends LocalLibraryService {
  final liked = <String>{};
  @override
  List<MusicLibrary> getLibraries() =>
      [MusicLibrary(id: 'fixture', name: 'Road music', trackCount: 0)];
  @override
  bool isFavourite(String trackId) => liked.contains(trackId);
  @override
  Future<void> toggleFavourite(Track track,
      {AddonService? addonService}) async {
    if (!liked.add(track.id)) liked.remove(track.id);
    notifyListeners();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  late _Library local;
  late HistoryService history;
  late AddonService addons;
  late DownloadManagerService downloads;
  late UpdateService updates;
  late _Player player;
  final song =
      Track(id: 'preview', title: 'Night Signals', artist: 'Studio Demo');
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
      if (Platform.environment.containsKey('BEATBOSS_REVIEW_FONTS')) ...[
        ('broken', 'broken.ttf'),
        ('broken_filled', 'broken_filled.ttf'),
        ('Inter', 'InterVariable.ttf'),
        ('Manrope', 'Manrope-Variable.ttf'),
        ('Fraunces', 'Fraunces-Variable.ttf'),
        ('NotoNaskhArabic', 'NotoNaskhArabic-Variable.ttf'),
      ],
      ('Roboto', 'GoogleSansFlex.ttf'),
      ('PlexArabic', 'PlexArabic-Regular.ttf'),
      ('SpaceMono', 'SpaceMono-Regular.ttf'),
      ('LexendDeca', 'LexendDeca-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf'),
    ]) {
      final bytes = await File('$fonts/$name').readAsBytes();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-settings-');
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
    await settings.setUiStyle(AppUiStyle.liquid);
    await settings.setEnableMarquee(false);
    local = _Library();
    history = HistoryService();
    addons = AddonService(settingsService: settings);
    downloads = DownloadManagerService(settingsService: settings);
    updates = UpdateService(settings);
    player = _Player(null);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    player.positionNotifier.dispose();
    player.dispose();
    downloads.dispose();
    addons.dispose();
    updates.dispose();
    local.dispose();
    history.dispose();
    settings.dispose();
    await Hive.close();
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), null);
    await dir.delete(recursive: true);
  });

  Future<void> phone(WidgetTester tester, Widget body,
      {Size size = const Size(390, 844), bool settle = true}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() async {
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    });
    await tester.binding.setSurfaceSize(size);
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
      ],
      child: Consumer<SettingsService>(
        builder: (context, s, _) => RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: s.isDarkMode
                  ? AppTheme.buildDarkTheme(uiStyle: s.uiStyle, fontFamily: s.fontFamily)
                  : AppTheme.buildLightTheme(uiStyle: s.uiStyle, fontFamily: s.fontFamily),
              home: Scaffold(body: SafeArea(child: body)),
            )),
      ),
    ));
    if (settle) await tester.pumpAndSettle();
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
        await File('$output/$name.png').writeAsBytes(data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    });
  }

  test('P07 seekbar IDs persist independently across theme changes', () async {
    await settings.setUiStyle(AppUiStyle.beatboss);
    for (final choice in PlayerSeekBar.styles) {
      await settings.setSeekbarStyle(choice.id);
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.seekbarStyle, 'normal');
      await settings.setUiStyle(AppUiStyle.beatboss);
      await settings.reloadFromStorage();
      expect(settings.seekbarStyle, choice.id);
    }
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('P07 seekbar choices menu $mode', (t) async {
      await t.runAsync(() async {
        await settings.setUiStyle(AppUiStyle.beatboss);
        await settings.setTheme(mode);
      });
      final selections = <String>[];
      await phone(t, Center(child: PopupMenuButton<String>(
        onSelected: selections.add,
        itemBuilder: (context) => seekbarMenuItems(
          current: 'dots', scheme: Theme.of(context).colorScheme,
          thickness: 3.5, amplitude: 3.5,
        ),
        child: const Text('Open menu'),
      )), size: const Size(320, 740));
      await t.tap(find.text('Open menu'));
      await t.pumpAndSettle();
      expect(find.byType(PlayerSeekBar), findsNWidgets(PlayerSeekBar.styles.length));
      await capture(t, 'menu-$mode');
      final sample = find.byWidgetPredicate((w) => w is PlayerSeekBar && w.style == 'segmented');
      await t.tapAt(t.getCenter(sample));
      await t.pumpAndSettle();
      expect(selections, ['seekbar:segmented']);
      expect(t.takeException(), isNull);
    });

    testWidgets('P07 seekbar choices $mode', (t) async {
      await t.runAsync(() async {
        await settings.setUiStyle(AppUiStyle.beatboss);
        await settings.setTheme(mode);
      });
      final saved = <String>[];
      await phone(t, SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.all(16),
        child: SeekbarChoices(
          current: 'normal',
          thickness: 3.5,
          amplitude: 3.5,
          onApply: saved.add,
        ),
      )), size: const Size(320, 640));
      final bar = find.byType(PlayerSeekBar);
      for (final item in PlayerSeekBar.styles) {
        await t.tap(find.text(item.label));
        await t.pump();
        await t.pump(const Duration(milliseconds: 350));
        expect(t.widget<PlayerSeekBar>(bar).style, item.id);
        expect(saved, isEmpty);
        await capture(t, 'seek-$mode-${item.id}');
      }
      await t.tap(find.text('Reset'));
      await t.pumpAndSettle();
      expect(t.widget<PlayerSeekBar>(bar).style, 'normal');
      await t.tap(find.text('Dots'));
      await t.pumpAndSettle();
      await t.tap(find.text(MaterialLocalizations.of(t.element(bar)).cancelButtonLabel));
      await t.pumpAndSettle();
      expect(t.widget<PlayerSeekBar>(bar).style, 'normal');
      await t.tap(find.text('Segmented'));
      await t.pumpAndSettle();
      await t.tap(find.text('Apply'));
      await t.pumpAndSettle();
      expect(saved, ['segmented']);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('P07 seekbar drags clamp and vertical scroll does not seek', (t) async {
    for (final style in ['dots', 'rounded', 'thin', 'segmented', 'wavy']) {
      final positions = <int>[];
      await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
        child: Column(children: [
          PlayerSeekBar(style: style, value: 500, bufferedValue: 700,
              isDark: false, isPlaying: false, seed: 'test', onChanged: positions.add),
          const SizedBox(height: 1300),
        ]),
      ))));
      final bar = find.byType(PlayerSeekBar);
      await t.ensureVisible(bar);
      await t.pumpAndSettle();
      expect(t.getSize(bar).height, greaterThanOrEqualTo(44));
      final center = t.getCenter(bar);
      await t.tapAt(center);
      expect(positions.single, 500);
      await t.dragFrom(center, const Offset(1000, 0));
      expect(positions.last, 1000);
      await t.dragFrom(center, const Offset(-1000, 0));
      expect(positions.last, 0);
      positions.clear();
      final gesture = await t.startGesture(center);
      await t.pump(const Duration(milliseconds: 180));
      await gesture.moveBy(const Offset(0, -130));
      await gesture.up();
      await t.pumpAndSettle();
      expect(positions, isEmpty);
    }
  });

  Future<File> renderVinylFixture(WidgetTester t) async {
    final poster = File('${dir.path}/cover.png');
    await t.runAsync(() async {
      final recorder = ui.PictureRecorder();
      const size = Size(490, 490);
      const PlayerDesignDemoCover().paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(490, 490);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await poster.writeAsBytes(bytes.buffer.asUint8List());
      } finally {
        image.dispose();
        picture.dispose();
      }
    });
    return poster;
  }

  for (final mode in ['dark', 'light']) {
    testWidgets('P07 controls render pinned shortcuts $mode', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 700);
      addTearDown(t.view.reset);
      await t.runAsync(() => settings.setTheme(mode));
      await phone(t, const PlayerControlsPage(), size: const Size(360, 700));
      final preview = find.byType(ArtworkSwipeDeck);
      final top = t.getTopLeft(preview);
      final timer = find.byKey(const ValueKey('edit-timer'));
      await t.scrollUntilVisible(timer, 120,
          scrollable: find.descendant(of: find.byType(ListView),
              matching: find.byType(Scrollable)).first);
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: timer, matching: find.byType(Text)));
      await t.pumpAndSettle();
      expect(t.getTopLeft(preview), top);
      expect(find.byKey(const ValueKey('shortcut-timer')), findsOneWidget);
      expect(settings.extraControls, ExtraControl.defaults);
      expect(player.timerRequest, isNull);
      await capture(t, 'pinned-$mode');
      await t.scrollUntilVisible(find.byType(SwitchListTile), 100,
          scrollable: find.descendant(of: find.byType(ListView),
              matching: find.byType(Scrollable)).first);
      await t.pumpAndSettle();
      await t.tap(find.byType(SwitchListTile));
      await t.pumpAndSettle();
      await t.tap(preview);
      await t.pump(const Duration(milliseconds: 90));
      await t.tap(preview);
      await t.pumpAndSettle();
      expect(find.text('Favourite toggled · Preview only'), findsOneWidget);
      expect(local.liked, isEmpty);
      expect(settings.doubleTapCover, isFalse);
      await capture(t, 'gesture-$mode');
      final hold = find.byKey(const ValueKey('hold-timer'));
      await t.scrollUntilVisible(hold, 100,
          scrollable: find.descendant(of: find.byType(ListView),
              matching: find.byType(Scrollable)).first);
      await t.pumpAndSettle();
      await t.tap(hold);
      await t.pumpAndSettle();
      await t.longPress(preview);
      await t.pumpAndSettle();
      expect(find.text('Sleep timer · Preview only'), findsOneWidget);
      expect(settings.coverHold, isNull);
      expect(player.timerRequest, isNull);
    });
  }

  for (final style in ['bars', 'particleOrb', 'voiceOrb', 'pixelWater']) {
    testWidgets('P11 lifecycle $style only consumes PCM while playing', (t) async {
      final feed = StreamController<PcmFrame>.broadcast();
      player.pcmStream = feed.stream;
      addTearDown(feed.close);
      player.currentTrack = song;
      player.updateTransport(playing: false);
      await phone(t, AudioVisualizerView(styleOverride: style, height: 100),
          settle: false);
      expect(feed.hasListener, isFalse);
      for (final (playing, buffering) in [
        (true, false),
        (true, true),
        (false, true),
        (false, false),
        (true, false),
      ]) {
        player.updateTransport(playing: playing, buffering: buffering);
        await t.pump();
        expect(feed.hasListener, playing && !buffering);
      }
      await t.pumpWidget(const SizedBox());
      expect(feed.hasListener, isFalse);
    });
  }

  for (final style in ['bars', 'particleOrb', 'voiceOrb', 'pixelWater']) {
    testWidgets('P11 lifecycle $style releases audio before the next frame', (t) async {
      final feed = StreamController<PcmFrame>.broadcast();
      player.pcmStream = feed.stream;
      addTearDown(feed.close);
      player.currentTrack = song;
      player.updateTransport(playing: true);
      await phone(t, AudioVisualizerView(styleOverride: style, height: 100),
          settle: false);
      expect(feed.hasListener, isTrue);
      try {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        // Background transitions may suspend frame production immediately.
        expect(feed.hasListener, isFalse);
        expect(player.isPlaying, isTrue);
      } finally {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      await t.pump();
      expect(feed.hasListener, isTrue);
      expect(player.playPresses, 0);
      await t.pumpWidget(const SizedBox());
      expect(feed.hasListener, isFalse);
    });
  }


  testWidgets('P11 lifecycle releases PCM under muted routes and resumes', (t) async {
    final feed = StreamController<PcmFrame>.broadcast();
    player.pcmStream = feed.stream;
    addTearDown(feed.close);
    player.updateTransport(playing: true);
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    await phone(t, ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (_, active, child) => TickerMode(enabled: active, child: child!),
      child: const AudioVisualizerView(styleOverride: 'bars', height: 100),
    ), settle: false);
    expect(feed.hasListener, isTrue);
    for (final enabled in [false, true, false, true]) {
      visible.value = enabled;
      await t.pump();
      expect(feed.hasListener, enabled);
    }
    await t.pumpWidget(const SizedBox());
    expect(feed.hasListener, isFalse);
  });

  test('P11 legacy IDs survive reload and temporary Particle Orb override', () async {
    const legacy = {
      'off', 'particleOrb', 'voiceOrb', 'pixelWater', 'bars', 'upwardBars',
      'mirrorSpectrum', 'capsuleBars', 'dotSpectrum', 'wave', 'ribbon',
      'minimalLine', 'orb', 'liquidOrb', 'halo', 'pulseRings', 'voiceBloom',
    };
    final ids = AudioVisualizerView.styles.map((style) => style.id);
    expect(ids.toSet(), containsAll(legacy));
    expect(ids.toSet().length, ids.length);
    for (final id in legacy) {
      await settings.setVisualizerStyle(id);
      if (id != 'particleOrb') {
        await settings.setUseParticleOrb(true);
        await settings.reloadFromStorage();
        expect(settings.visualizerStyle, 'particleOrb');
        await settings.setUseParticleOrb(false);
      }
      await settings.reloadFromStorage();
      expect(settings.visualizerStyle, id, reason: id);
    }
  });

  for (final style in AppUiStyle.values.where((s) => s != AppUiStyle.liquid)) {
    for (final mode in ['dark', 'light']) {
      testWidgets('P07 controls render ${style.name} $mode', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.reset);
        final poster = await renderVinylFixture(t);
        player.currentTrack = song.copyWith(albumCover: poster.path);
        player.updateTransport(playing: false);
        const expected = [ExtraControl.queue, ExtraControl.lyrics,
            ExtraControl.timer, ExtraControl.stats];
        await t.runAsync(() async {
          await settings.setUiStyle(style);
          await settings.setTheme(mode);
          if (Platform.environment.containsKey('BEATBOSS_REVIEW_FONTS')) {
            await settings.setFontFamily('Manrope');
          }
          await settings.setUseDynamicPlayerColors(false);
          await settings.setVisualizerArtworkGradient(false);
          await settings.setMiniDesign(MiniPlayerDesign.floating);
          await settings.setPlayerControls(expected, TrackSwipe.reverse);
        });
        final row = find.byType(PlayerShortcuts);
        await phone(t, const PlayerControlsPage());
        expect(t.widget<PlayerShortcuts>(row).items, expected);
        await t.tap(find.byKey(const ValueKey('shortcut-timer')));
        await t.pumpAndSettle();
        expect(player.timerRequest, isNull);
        await capture(t, 'cross-$mode-preview-${style.name}');
        await t.pumpWidget(const SizedBox());
        await phone(t, const Center(child: PlayerBar()));
        await t.tap(find.text('Night Signals'));
        await t.pumpAndSettle();
        for (var i = 0; i < 35; i++) {
          final images = t.widgetList<RawImage>(find.byType(RawImage));
          if (images.isNotEmpty && images.every((w) => w.image != null)) break;
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await t.pump(const Duration(milliseconds: 30));
        }
        await t.pump(const Duration(milliseconds: 500));
        await t.pumpAndSettle();
        expect(t.widget<PlayerShortcuts>(row).items, expected);
        expect(t.getCenter(find.byKey(const ValueKey('shortcut-queue'))).dx,
            lessThan(t.getCenter(find.byKey(const ValueKey('shortcut-lyrics'))).dx));
        if (style == AppUiStyle.mornye) {
          final backdrop = find.descendant(of: find.byType(ImageFiltered),
              matching: find.byType(RawImage));
          expect(t.widgetList<RawImage>(backdrop).any((w) => w.image != null), isTrue);
        }
        await capture(t, 'cross-$mode-live-${style.name}');
        await t.runAsync(() => settings.setPlayerControls([], TrackSwipe.off));
        await t.pumpAndSettle();
        expect(t.widget<PlayerShortcuts>(row).items, isEmpty);
        expect(find.byKey(const ValueKey('shortcut-timer')), findsNothing);
        expect([player.nextPresses, player.previousPresses, player.playPresses], [0,0,0]);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  test('P07 controls persist ordering and hidden state by theme', () async {
    expect(ExtraControl.read('queue,unknown,queue,timer'),
        [ExtraControl.queue, ExtraControl.timer]);
    expect(ExtraControl.read('future'), ExtraControl.defaults);
    expect(TrackSwipe.read('future'), TrackSwipe.standard);
    await settings.setPlayerControls([ExtraControl.stats, ExtraControl.timer], TrackSwipe.reverse);
    await settings.setUiStyle(AppUiStyle.aurora);
    expect(settings.extraControls, ExtraControl.defaults);
    expect(settings.trackSwipe, TrackSwipe.standard);
    await settings.setPlayerControls([], TrackSwipe.off);
    await settings.reloadFromStorage();
    expect(settings.extraControls, isEmpty);
    await settings.setUiStyle(AppUiStyle.liquid);
    expect(settings.extraControls, [ExtraControl.stats, ExtraControl.timer]);
    expect(settings.trackSwipe, TrackSwipe.reverse);
    await settings.setUiStyle(AppUiStyle.aurora);
    expect(settings.extraControls, isEmpty);
    expect(settings.trackSwipe, TrackSwipe.off);
  });

  testWidgets('P07 controls mini gestures reverse and disable', (t) async {
    player.currentTrack = song;
    player.updateTransport(playing: false);
    await t.runAsync(() async {
      await settings.setMiniDesign(MiniPlayerDesign.compact);
      await settings.setPlayerControls([], TrackSwipe.reverse);
    });
    await phone(t, Center(child: SizedBox(height: 58, child:
        LiquidMobileMiniBar(track: song, player: player, isDark: true))));
    final strip = find.byType(MiniStrip);
    await t.fling(strip, const Offset(-130, 0), 900);
    await t.pumpAndSettle();
    expect(player.previousPresses, 1);
    await t.runAsync(() => settings.setPlayerControls([], TrackSwipe.off));
    await t.pumpAndSettle();
    await t.fling(strip, const Offset(-130, 0), 900);
    await t.pumpAndSettle();
    expect([player.previousPresses, player.nextPresses], [1, 0]);
    await t.tap(find.byTooltip('Play'));
    expect(player.playPresses, 1);
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('P07 controls render $mode', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final poster = await renderVinylFixture(t);
      player.currentTrack = song.copyWith(albumCover: poster.path);
      player.updateTransport(playing: false);
      await t.runAsync(() async {
        await settings.setTheme(mode);
        await settings.setUseDynamicPlayerColors(false);
        await settings.setVisualizerArtworkGradient(false);
      });
      await phone(t, const SettingsScreen());
      final menu = find.text('Player controls');
      await t.ensureVisible(menu);
      await t.pumpAndSettle();
      await t.tap(menu);
      await t.pumpAndSettle();
      expect(find.byType(PlayerControlsPage), findsOneWidget);
      await t.tap(find.text('Reverse'));
      await t.pumpAndSettle();
      await t.fling(find.byType(ArtworkSwipeDeck), const Offset(-170, 0), 900);
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(find.text('Previous track'), findsOneWidget);
      expect([player.previousPresses, player.nextPresses], [0, 0]);
      for (final id in ['timer', 'stats']) {
        final box = find.descendant(of: find.byKey(ValueKey('edit-$id')),
            matching: find.byType(Checkbox));
        await t.ensureVisible(box);
        await t.pumpAndSettle();
        await t.tap(box);
        await t.pumpAndSettle();
      }
      await t.tap(find.byTooltip('Move Queue up'));
      await t.pumpAndSettle();
      final expected = [ExtraControl.queue, ExtraControl.lyrics,
          ExtraControl.timer, ExtraControl.stats];
      expect(t.widget<PlayerShortcuts>(find.byType(PlayerShortcuts)).items, expected);
      expect(settings.extraControls, ExtraControl.defaults);
      await capture(t, 'controls-$mode-preview');
      await t.runAsync(() async {
        final applied = Completer<void>();
        void changed() {
          if (settings.trackSwipe == TrackSwipe.reverse && !applied.isCompleted) {
            applied.complete();
          }
        }
        settings.addListener(changed);
        try {
          await t.tap(find.text('Apply'));
          await applied.future.timeout(const Duration(seconds: 3));
        } finally {
          settings.removeListener(changed);
        }
      });
      await t.pumpAndSettle();
      expect(find.byType(PlayerControlsPage), findsNothing);
      await t.runAsync(settings.reloadFromStorage);
      expect(settings.extraControls, expected);
      expect(settings.trackSwipe, TrackSwipe.reverse);
      await t.pumpAndSettle();
      await t.tap(menu);
      await t.pumpAndSettle();
      await t.tap(find.text('Reset'));
      await t.pumpAndSettle();
      expect(t.widget<PlayerShortcuts>(find.byType(PlayerShortcuts)).items, ExtraControl.defaults);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(settings.extraControls, expected);
      await t.pumpWidget(const SizedBox());
      await phone(t, Builder(builder: (ctx) => TextButton(
        onPressed: () => showLiquidExpandedPlayer(ctx), child: const Text('Open controls'))));
      await t.tap(find.text('Open controls'));
      await t.pumpAndSettle();
      final cover = find.descendant(of: find.byType(ArtworkSwipeDeck),
          matching: find.byType(RawImage));
      bool ready() => t.widgetList<RawImage>(cover).any((w) => w.image != null);
      for (var i = 0; i < 35 && !ready(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await t.pump(const Duration(milliseconds: 30));
      }
      expect(ready(), isTrue);
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      expect(t.widget<PlayerShortcuts>(find.byType(PlayerShortcuts)).items, expected);
      expect(t.getCenter(find.byTooltip('Queue')).dx, lessThan(t.getCenter(find.byTooltip('Lyrics')).dx));
      await capture(t, 'controls-$mode-live');
      await t.runAsync(() => settings.setPlayerControls(expected, TrackSwipe.off,
          doubleTap: true, holdId: ExtraControl.timer.id));
      await t.pumpAndSettle();
      final deck = find.byType(ArtworkSwipeDeck);
      await t.tap(deck);
      await t.pump(const Duration(milliseconds: 90));
      await t.tap(deck);
      await t.pumpAndSettle();
      expect(local.isFavourite(song.id), isTrue);
      expect(player.playPresses, 0);
      await t.longPress(deck);
      await t.pumpAndSettle();
      expect(find.text('15 minutes'), findsOneWidget);
      expect(player.timerRequest, isNull);
      Navigator.pop(t.element(find.text('15 minutes')));
      await t.pumpAndSettle();
      await t.runAsync(() => settings.setPlayerControls([], TrackSwipe.off));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.lyrics_outlined), findsNothing);
      expect(find.byIcon(Icons.queue_music), findsNothing);
      expect(find.byIcon(CupertinoIcons.play_fill), findsOneWidget);
      expect(player.positionNotifier.value.inSeconds, 102);
      await t.tap(find.bySemanticsLabel('Close Now Playing'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  test('P07 mini isolated profiles survive reload and reset', () async {
    expect(settings.miniDesign, isNull);
    expect(MiniPlayerDesign.read('future'), isNull);
    final styles = AppUiStyle.values;
    for (var i = 0; i < styles.length; i++) {
      await settings.setUiStyle(styles[i]);
      await settings.setMiniDesign(MiniPlayerDesign.values[i % 5]);
    }
    await settings.reloadFromStorage();
    for (var i = styles.length - 1; i >= 0; i--) {
      await settings.setUiStyle(styles[i]);
      expect(settings.miniDesign, MiniPlayerDesign.values[i % 5]);
    }
    await settings.setMiniDesign(null);
    await settings.reloadFromStorage();
    expect(settings.miniDesign, isNull);
    await settings.setUiStyle(styles[1]);
    expect(settings.miniDesign, MiniPlayerDesign.floating);
  });

  for (final mode in ['dark', 'light', 'narrow']) {
    testWidgets('P07 mini render $mode', (t) async {
      final poster = await renderVinylFixture(t);
      final track = song.copyWith(albumCover: poster.path);
      final narrow = mode == 'narrow';
      await t.runAsync(() async {
        await settings.setTheme(mode == 'light' ? 'light' : 'dark');
        await history.addPlayed(track);
      });
      player.currentTrack = track;
      player.updateTransport(playing: false);
      final size = narrow ? const Size(320, 640) : const Size(390, 844);
      Widget scale(Widget body) => Builder(builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(narrow ? 1.4 : 1)),
          child: body));
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      Future<void> settleArt() async {
        final covers = find.descendant(of: find.byType(MiniStrip),
            matching: find.byType(RawImage));
        bool ready() {
          final expected = t.widgetList<MiniStrip>(find.byType(MiniStrip))
              .where((w) => w.design != MiniPlayerDesign.compact).length;
          final images = t.widgetList<RawImage>(covers);
          return images.length >= expected && images.every((w) => w.image != null);
        }
        for (var i = 0; i < 35 && !ready(); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await t.pump(const Duration(milliseconds: 30));
        }
        expect(ready(), isTrue);
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
      }
      await phone(t, scale(const MiniPlayerPicker()), size: size);
      await settleArt();
      await capture(t, 'minipicker-$mode');
      for (final design in MiniPlayerDesign.values) {
        final option = find.byKey(ValueKey('mini-choice-${design.id}'));
        await t.ensureVisible(option);
        await t.pumpAndSettle();
        await t.tap(option);
        await t.pumpAndSettle();
        expect(settings.miniDesign, isNull);
      }
      expect([player.playPresses, player.nextPresses], [0, 0]);
      await settleArt();
      await capture(t, 'minipicker-end-$mode');
      await t.pumpWidget(const SizedBox());
      for (final design in MiniPlayerDesign.values) {
        await t.runAsync(() => settings.setMiniDesign(design));
        await phone(t, scale(Center(child: SizedBox(
          width: narrow ? 212 : 360, height: 58,
          child: LiquidMobileMiniBar(track: track, player: player,
              isDark: mode != 'light', compact: narrow),
        ))), size: size);
        await settleArt();
        expect(t.widget<MiniStrip>(find.byType(MiniStrip)).design, design);
        await capture(t, 'ministrip-$mode-${design.id}');
        final count = player.playPresses;
        await t.tap(find.byTooltip('Play'));
        expect(player.playPresses, count + 1);
        expect(player.positionNotifier.value.inSeconds, 102);
        expect(t.takeException(), isNull);
      }
      await t.fling(find.byType(MiniStrip), const Offset(-130, 0), 900);
      await t.pumpAndSettle();
      expect(player.nextPresses, 1);
      await t.fling(find.byType(MiniStrip), const Offset(130, 0), 900);
      await t.pumpAndSettle();
      expect(player.previousPresses, 1);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('P07 mini saves on Apply and discards on back', (t) async {
    await phone(t, const SettingsScreen());
    Future<void> open() async {
      await t.tap(find.text('Mini Player'));
      await t.pumpAndSettle();
      expect(find.byType(MiniPlayerPicker), findsOneWidget);
    }
    const option = ValueKey('mini-choice-floating');
    await open();
    await t.tap(find.byKey(option));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(settings.miniDesign, isNull);
    await open();
    await t.tap(find.byKey(option));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final done = Completer<void>();
      void changed() {
        if (settings.miniDesign == MiniPlayerDesign.floating && !done.isCompleted) {
          done.complete();
        }
      }
      settings.addListener(changed);
      try {
        await t.tap(find.text('Apply'));
        await done.future.timeout(const Duration(seconds: 3));
      } finally {
        settings.removeListener(changed);
      }
    });
    await t.pumpAndSettle();
    expect(find.byType(MiniPlayerPicker), findsNothing);
    await t.runAsync(settings.reloadFromStorage);
    expect(settings.miniDesign, MiniPlayerDesign.floating);
    expect([player.playPresses, player.nextPresses, player.previousPresses], [0, 0, 0]);
  });

  testWidgets('P07 mini routes honor the per-theme choice', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    player.currentTrack = song;
    player.updateTransport(playing: false);
    for (final style in AppUiStyle.values) {
      await t.runAsync(() async {
        await settings.setUiStyle(style);
        await settings.setMiniDesign(MiniPlayerDesign.floating);
      });
      await phone(t, const Center(child: PlayerBar()));
      expect(t.widget<MiniStrip>(find.byType(MiniStrip)).design, MiniPlayerDesign.floating);
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Settings expose everyday choices and preserve advanced settings',
      (tester) async {
    await phone(tester, const SettingsScreen());
    expect(find.text('Theme & Colors'), findsOneWidget);
    expect(find.text('App icon'), findsOneWidget);
    expect(find.text('Audio Output Driver'), findsNothing);
    expect(find.text('custom futures'), findsNothing);
    await capture(tester, 'BeatBoss-Settings-Liquid');
    await tester.scrollUntilVisible(find.text('Advanced settings'), 180,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Advanced settings')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced settings'));
    await tester.pumpAndSettle();
    expect(find.text('Playback & audio'), findsOneWidget);
    expect(find.text('custom futures'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'BeatBoss-Advanced-Liquid');
    await tester.tap(find.text('custom futures'));
    await tester.pumpAndSettle();
    expect(find.text('Spinning Vinyl'), findsOneWidget);
    expect(find.text('Particle Orb'), findsWidgets);
    expect(find.text('Animated Cover Colors'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'BeatBoss-Custom-Futures');
  });

  testWidgets(
      'vinyl spins with playback, pauses, respects motion settings and can be turned off',
      (tester) async {
    final path = '${dir.path}/vinyl-cover.png';
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const extent = Rect.fromLTWH(0, 0, 128, 128);
      canvas.drawRect(
          extent,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14C6DB), Color(0xFF234996), Color(0xFFFD9E36)],
            ).createShader(extent));
      canvas.drawCircle(
          const Offset(85, 41), 24, Paint()..color = const Color(0xFFFFDA85));
      final picture = recorder.endRecording();
      final art = await picture.toImage(128, 128);
      final png = (await art.toByteData(format: ui.ImageByteFormat.png))!;
      await File(path).writeAsBytes(png.buffer.asUint8List());
      art.dispose();
      picture.dispose();
    });
    final track = Track(
        id: 'vinyl-fixture',
        title: song.title,
        artist: song.artist,
        albumCover: path);
    player.currentTrack = track;
    player.updateTransport(playing: false);
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    await phone(
        tester,
        Center(
            child: ValueListenableBuilder<bool>(
          valueListenable: reduced,
          builder: (context, reduce, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: SizedBox(
                width: 355,
                height: 60,
                child: LiquidMobileMiniBar(
                  track: track,
                  player: player,
                  isDark: true,
                )),
          ),
        )));
    final vinyl = find.byType(MiniPlayerVinyl);
    final rotation =
        find.descendant(of: vinyl, matching: find.byType(RotationTransition));
    double angle() => tester.widget<RotationTransition>(rotation).turns.value;
    expect(settings.miniPlayerVinyl, isTrue);
    expect(vinyl, findsOneWidget);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .minHeight,
        2.5);
    expect(angle(), 0);
    final picture = find.descendant(of: vinyl, matching: find.byType(RawImage));
    bool loaded() =>
        tester.widgetList<RawImage>(picture).any((item) => item.image != null);
    for (var attempt = 0; attempt < 24 && !loaded(); attempt++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 45)));
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(loaded(), isTrue);
    player.updateTransport(playing: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(angle(), closeTo(0.25, 0.01));
    await capture(tester, 'BeatBoss-Mini-Vinyl-playing');
    player.updateTransport(playing: false);
    await tester.pump();
    final stopped = angle();
    await tester.pump(const Duration(milliseconds: 450));
    expect(angle(), stopped);
    player.updateTransport(playing: true, buffering: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 310));
    expect(angle(), stopped);
    player.updateTransport(playing: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 340));
    expect(angle(), isNot(stopped));
    reduced.value = true;
    await tester.pump();
    final reduceStops = angle();
    await tester.pump(const Duration(milliseconds: 450));
    expect(angle(), reduceStops);
    await tester.runAsync(() => settings.setMiniPlayerVinyl(false));
    await tester.pump();
    expect(vinyl, findsNothing);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .minHeight,
        2.5);
    final original = find.byType(RawImage);
    bool originalLoaded() => tester.widgetList<RawImage>(original).any(
        (item) => item.image != null && item.width == 40 && item.height == 40);
    for (var attempt = 0; attempt < 24 && !originalLoaded(); attempt++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 45)));
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(originalLoaded(), isTrue);
    await capture(tester, 'BeatBoss-Mini-Vinyl-off');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'all supplied icons appear, native state switches or resets and errors do not change it',
      (tester) async {
    String? active;
    bool reject = false;
    final channel = AppIconPicker.channel;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'state') return {'supported': true, 'active': active};
      if (call.method == 'set') {
        if (reject) throw PlatformException(code: 'change_failed');
        active = call.arguments as String?;
      }
      return null;
    });
    await phone(tester, const SettingsScreen());
    await tester.tap(find.text('App icon'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(10));
    expect(find.text('Indigo Pink'), findsOneWidget);
    await tester.tap(find.text('Blue'));
    await tester.pumpAndSettle();
    expect(active, 'AppIconGlacier');
    if (Platform.environment['BEATBOSS_TEST_PREVIEWS'] != null) {
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element)
              .timeout(const Duration(seconds: 4));
        }
      });
      await tester.pumpAndSettle();
    }
    await capture(tester, 'BeatBoss-Supplied-App-Icons');
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(active, isNull);
    reject = true;
    await tester.tap(find.text('Green Teal'));
    await tester.pumpAndSettle();
    expect(active, isNull);
    expect(
        find.text('Could not change the app icon. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('private search skips history and clears text on exit',
      (tester) async {
    await tester.runAsync(() => settings.setUiStyle(AppUiStyle.beatboss));
    await phone(tester, const SearchScreen(), size: const Size(430, 932));
    final toggle = find.byKey(const Key('private-search'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'private song');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(history.recentSearches, isEmpty);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('private song'), findsNothing);
  });

  test('P07 controls preserve transport order per theme', () async {
    for (final order in TransportOrder.values) {
      await settings.setPlayerControls(ExtraControl.defaults, TrackSwipe.standard, order: order);
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.transportOrder, TransportOrder.standard);
      await settings.setUiStyle(AppUiStyle.liquid);
      await settings.reloadFromStorage();
      expect(settings.transportOrder, order);
    }
  });

  test('P08 each home layout round trips without touching another theme', () async {
    expect(HomeLayout.read('invalid'), HomeLayout.theme);
    for (final layout in HomeLayout.values) {
      await settings.setHomeLayout(layout);
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.homeLayout, HomeLayout.theme);
      await settings.setUiStyle(AppUiStyle.liquid);
      await settings.reloadFromStorage();
      expect(settings.homeLayout, layout);
    }
  });

  testWidgets('P08 Home compositions are isolated drafts', (t) async {
    await phone(t, const HomeLayoutPicker());
    for (final layout in HomeLayout.values.skip(1)) {
      final chip = find.text(layout.label);
      await t.ensureVisible(chip);
      await t.pumpAndSettle();
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(settings.homeLayout, HomeLayout.theme);
      expect(player.playPresses, 0);
    }
  });

  test('P08 startup route resolves per theme and falls back safely', () async {
    expect(StartPage.read('unknown'), StartPage.home);
    expect(StartPage.search.resolve([0, 1, 2]), 0);
    expect(StartPage.library.resolve([3, 2]), 3);
    expect(StartPage.search.resolve([0, 1, 2, 3]), 3);
    for (final target in StartPage.values) {
      await settings.setStartPage(target);
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.startPage, StartPage.home);
      await settings.setUiStyle(AppUiStyle.liquid);
      await settings.reloadFromStorage();
      expect(settings.startPage, target);
    }
  });

  testWidgets('P08 start page draft does not switch tabs or change playback', (t) async {
    await phone(t, const StartPagePicker());
    await t.tap(find.byKey(const ValueKey('start-library')));
    await t.pumpAndSettle();
    expect(settings.startPage, StartPage.home);
    expect(player.playPresses, 0);
    await t.tap(find.text('Reset'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });

  testWidgets('settings search opens shortcuts without changing playback', (tester) async {
    await phone(tester, const SettingsScreen());
    await tester.tap(find.byKey(const Key('settings-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'اختصارات');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Player controls'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerControlsPage), findsOneWidget);
    expect(player.playPresses, 0);
  });

  testWidgets('settings search matches Arabic and opens the lyric editor',
      (tester) async {
    await phone(tester, const SettingsScreen());
    await tester.tap(find.byKey(const Key('settings-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'كَلِمات');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lyrics'));
    await tester.pumpAndSettle();
    expect(find.byType(LyricsAppearancePage), findsOneWidget);
  });

  testWidgets('theme gallery does not persist a draft', (tester) async {
    await phone(tester, const AppearanceGallery());
    await tester.tap(find.byKey(const ValueKey('preview-beatboss')));
    await tester.pumpAndSettle();
    expect(settings.uiStyle, AppUiStyle.liquid);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });

  testWidgets('lyrics preview edits a draft without seeking or saving',
      (tester) async {
    await phone(tester, const LyricsAppearancePage(),
        size: const Size(320, 640));
    final size = find.byKey(const Key('lyrics-size'), skipOffstage: false);
    await tester.ensureVisible(size);
    await tester.pumpAndSettle();
    await tester.drag(size, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(size).value, greaterThan(20));
    expect(settings.lyricsFontSize, 20);
    final line = find.text('Take me home', skipOffstage: false);
    await tester.ensureVisible(line);
    await tester.pumpAndSettle();
    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(player.positionNotifier.value, const Duration(seconds: 102));
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(size).value, 20);
    expect(settings.lyricsDimOpacity, .22);
  });

  test('each style keeps a separate visualizer and card shape', () async {
    for (final style in AppUiStyle.values) {
      await settings.setUiStyle(style);
      await settings.setCardRadius(4.0 + style.index);
      await settings.setVisualizerColorStrength(style.index / 10);
      await settings.setMiniPlayerVinyl(style.index.isEven);
      await settings.setVisualizerStyle('bars');
      await settings.setUseParticleOrb(true);
    }
    for (final style in AppUiStyle.values.reversed) {
      await settings.setUiStyle(style);
      expect(settings.cardRadius, 4.0 + style.index);
      expect(settings.visualizerColorStrength, style.index / 10);
      expect(settings.miniPlayerVinyl, style.index.isEven);
      await settings.setUseParticleOrb(false);
      expect(settings.visualizerStyle, 'bars');
    }
  });

  test('appearance follows the style across switches and restart', () async {
    const blue = 0xFF3185DD;
    const pink = 0xFFCB537B;
    final box = Hive.box('beatboss_settings');
    await box.put('accent_color', blue);
    await settings.reloadFromStorage();
    await settings.setPlayerDesign(PlayerDesign.vinyl);
    await settings.setLyricsFontSize(26);
    await settings.setLyricsCentered(false);
    await settings.setSeekbarHeight(5);

    await settings.setUiStyle(AppUiStyle.monolith);
    expect(settings.accentColorValue, 0xFFE52A20);
    expect(settings.playerDesign, PlayerDesign.current);
    expect(settings.lyricsFontSize, 20);
    expect(settings.lyricsCentered, isTrue);
    expect(settings.referenceLyricsCentered, isFalse);
    expect(settings.seekbarHeight, 3.5);
    await settings.applyAccentTheme(pink, 0.5);
    await settings.setUiStyle(AppUiStyle.monolith);
    expect(settings.accentColorValue, pink);

    await settings.setUiStyle(AppUiStyle.liquid);
    expect(settings.accentColorValue, blue);
    expect(settings.playerDesign, PlayerDesign.vinyl);
    expect(settings.lyricsFontSize, 26);
    expect(settings.lyricsCentered, isFalse);
    expect(settings.seekbarHeight, 5);
    expect(settings.liquidDockTint, 0);
    expect(settings.enableMarquee, isFalse);

    await box.close();
    final reopened = SettingsService();
    addTearDown(reopened.dispose);
    await reopened.init();
    await reopened.setUiStyle(AppUiStyle.monolith);
    expect(reopened.accentColorValue, pink);
    expect(reopened.liquidDockTint, 0.5);
    expect(AppTheme.primaryGreen, const Color(pink));
  });

  testWidgets('all presets, custom accent and App Font still work',
      (tester) async {
    await phone(tester, const SettingsScreen(), size: const Size(320, 720));
    await tester.tap(find.text('Theme & Colors'));
    await tester.pumpAndSettle();
    Future<void> reveal(String text) async {
      await tester.scrollUntilVisible(find.text(text), 180,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(find.text(text)),
          alignment: .5);
      await tester.pumpAndSettle();
    }

    await reveal('All 13 accent colors');
    await tester.tap(find.text('All 13 accent colors'));
    await tester.pumpAndSettle();
    await reveal('Monolith Red');
    expect(find.text('Monolith Red'), findsOneWidget);
    await reveal('Custom color');
    await tester.tap(find.text('Custom color'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(AlertDialog))).pop();
    await tester.pumpAndSettle();
    await reveal('App Font');
    final fontRow = find.widgetWithText(ListTile, 'App Font');
    expect(fontRow, findsOneWidget);
    await tester.ensureVisible(fontRow);
    await tester.pumpAndSettle();
    await tester.tap(fontRow);
    await tester.pumpAndSettle();
    expect(find.text('Manrope'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'preset color applies across Liquid theme and haptics respect the toggle',
      (tester) async {
    final events = <MethodCall>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      events.add(call);
      return null;
    });
    await phone(tester, const SettingsScreen());
    await tester.tap(find.text('Theme & Colors'));
    await tester.pumpAndSettle();
    expect(find.text('Clear'), findsNothing);
    expect(find.text('Spotify Green'), findsOneWidget);
    await capture(tester, 'BeatBoss-Theme-Picker-Verified');
    await tester.tap(find.text('Electric Blue'));
    await tester.pumpAndSettle();
    expect(settings.accentColorValue, 0xFF1DB954);
    expect(find.text('LIQUID GLASS PREVIEW'), findsOneWidget);
    expect(find.text('Glass tint'), findsOneWidget);
    expect(settings.liquidDockTint, 0);
    await capture(tester, 'BeatBoss-Theme-Detail-Dark-Clear');
    final slider = find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider) +
        Offset(tester.getSize(slider).width * .4, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, greaterThan(.8));
    expect(settings.liquidDockTint, 0);
    await capture(tester, 'BeatBoss-Theme-Detail-Dark-Tinted');
    await tester.tap(find.text('Use Electric Blue'));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pumpAndSettle();
    expect(settings.accentColorValue, 0xFF3B82F6);
    expect(settings.uiStyle, AppUiStyle.liquid);
    expect(settings.useDynamicPlayerColors, isTrue);
    expect(settings.liquidDockTint, greaterThan(.8));
    expect(Hive.box('beatboss_settings').get('liquid_dock_tint'),
        settings.liquidDockTint);
    expect(find.text('Use Electric Blue'), findsNothing);
    expect(
        Theme.of(tester.element(find.text('Electric Blue')))
            .colorScheme
            .primary,
        const Color(0xFF3B82F6));
    expect(
        events.where((c) => c.method == 'HapticFeedback.vibrate'), isNotEmpty);
    await tester.runAsync(() => settings.setHapticFeedback(false));
    events.clear();
    BeatBossHaptics.tap(settings);
    await tester.pump();
    expect(events.where((c) => c.method == 'HapticFeedback.vibrate'), isEmpty);
  });

  testWidgets(
      'right swipe likes once and left swipe opens playlists without removing row',
      (tester) async {
    await phone(
        tester,
        Align(
            alignment: Alignment.topCenter,
            child: TrackListTile(track: song, tracks: [song], index: 0)));
    final tile = find.byType(TrackListTile);
    await tester.drag(tile, const Offset(160, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pumpAndSettle();
    expect(local.isFavourite(song.id), isTrue);
    expect(tile, findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.drag(tile, const Offset(160, 0));
    await tester.pumpAndSettle();
    expect(local.isFavourite(song.id), isTrue);
    await tester.drag(tile, const Offset(-180, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 45)));
    await tester.pumpAndSettle();
    expect(find.text('Road music'), findsOneWidget);
    expect(tile, findsOneWidget);
  });

  testWidgets(
      'cover reveal expands a measured thumbnail without replacing player state',
      (tester) async {
    final target = GlobalKey();
    final firstRect = Rect.fromLTWH(24, 208, 40, 40);
    await phone(tester, const SizedBox());
    await tester.pumpWidget(MaterialApp(
        home: NowPlayingCoverReveal(
      origin: NowPlayingCoverOrigin(song.id, firstRect, 12),
      targetKey: target,
      poster: (size) => SizedBox(
          key: const ValueKey('poster'),
          width: size.width,
          height: size.height),
      child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(key: target, width: 324, height: 290)),
    )));
    await tester.pump();
    expect(tester.getRect(find.byKey(const ValueKey('poster'))), firstRect);
    await tester.pump(const Duration(milliseconds: 170));
    expect(tester.getSize(find.byKey(const ValueKey('poster'))).width,
        inExclusiveRange(40, 324));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('poster')), findsNothing);
    expect(find.byKey(target), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('T16 Liquid pill routes whitespace and transport taps separately',
      (tester) async {
    // The modal reads MediaQuery from the view, not just the test surface.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    player.currentTrack = song;
    player.updateTransport(playing: false);
    await phone(
      tester,
      Center(
        child: SizedBox(
          width: 350,
          height: 62,
          child: LiquidMobileMiniBar(track: song, player: player, isDark: true),
        ),
      ),
    );
    final bar = find.byType(LiquidMobileMiniBar);
    await tester.tap(find.byIcon(CupertinoIcons.play_fill));
    await tester.pumpAndSettle();
    expect(player.playPresses, 1);
    expect(player.nextPresses, 0);
    expect(find.byType(PlayerSwipeDismissWrapper), findsNothing);
    await tester.tap(find.byIcon(CupertinoIcons.forward_fill));
    await tester.pumpAndSettle();
    expect(player.nextPresses, 1);
    expect(find.byType(PlayerSwipeDismissWrapper), findsNothing);

    final bounds = tester.getRect(bar);
    await tester.tapAt(bounds.topCenter + const Offset(0, 2));
    // The backdrop can keep animating after the cover reveal has finished.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byType(PlayerSwipeDismissWrapper), findsOneWidget);
    expect(player.playPresses, 1);
    expect(player.nextPresses, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('T16 Liquid timer has Material and dispatches the selected preset',
      (tester) async {
    await phone(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showSleepTimerSheet(context),
          child: const Text('Open timer'),
        ),
      ),
    );
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    final preset = find.text('15 minutes');
    expect(preset, findsOneWidget);
    expect(find.ancestor(of: preset, matching: find.byWidgetPredicate(
      (w) => w is Material && w.type == MaterialType.transparency,
    )), findsWidgets);
    await tester.tap(preset);
    await tester.pumpAndSettle();
    expect(player.timerRequest, const Duration(minutes: 15));
    expect(preset, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('T16 Liquid track actions render inside transparent Material',
      (tester) async {
    await phone(tester, Align(
      alignment: Alignment.topCenter,
      child: TrackListTile(track: song, tracks: [song], index: 0),
    ));
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    final action = find.byIcon(Icons.playlist_play);
    expect(action, findsOneWidget);
    expect(find.ancestor(of: action, matching: find.byWidgetPredicate(
      (w) => w is Material && w.type == MaterialType.transparency,
    )), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Liquid mini-player renders the existing progress strip, unchanged',
      (tester) async {
    player.currentTrack = song;
    player.updateTransport(playing: false);
    await phone(
        tester,
        Center(
            child: SizedBox(
          width: 350,
          height: 62,
          child: LiquidMobileMiniBar(track: song, player: player, isDark: true),
        )));
    final bar = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(.425, .001));
    expect(bar.minHeight, 2.5);
    expect(tester.takeException(), isNull);
    await capture(tester, 'BeatBoss-Mini-Player-Progress');
  });
  testWidgets('light preview preserves contrast and backs out without saving',
      (tester) async {
    await tester.runAsync(() => settings.setTheme('light'));
    await phone(tester, const SettingsScreen());
    await tester.tap(find.text('Theme & Colors'));
    await tester.pumpAndSettle();
    await capture(tester, 'BeatBoss-Theme-Picker-Light');
    await tester.tap(find.text('Spotify Green'));
    await tester.pumpAndSettle();
    final slider = find.byType(Slider);
    expect(tester.widget<Slider>(slider).value, 0);
    expect(find.text('Selected'), findsOneWidget);
    await capture(tester, 'BeatBoss-Theme-Detail-Light-Clear');
    await tester.tapAt(tester.getCenter(slider) +
        Offset(tester.getSize(slider).width * .4, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, greaterThan(.8));
    expect(find.text('Save glass tint'), findsOneWidget);
    await capture(tester, 'BeatBoss-Theme-Detail-Light-Tinted');
    Navigator.of(tester.element(slider)).pop();
    await tester.pumpAndSettle();
    expect(settings.liquidDockTint, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Player Design saves only on confirmation and reopens on that choice',
      (tester) async {
    // Exercise the real history path without a remote thumbnail cache timer.
    await tester.runAsync(() => history.addPlayed(song));
    await phone(tester, const SettingsScreen());
    expect(settings.playerDesign, PlayerDesign.current);
    await tester.tap(find.text('Player Design'));
    await tester.pumpAndSettle();
    expect(find.text('Selected'), findsOneWidget);
    final side = tester.widget<Transform>(
        find.byKey(const ValueKey('player-design-card-classic_square')));
    expect(side.transform.getTranslation().y, closeTo(16, .1));
    await capture(tester, 'BeatBoss-Player-Design-Implemented');

    final carousel = find.byKey(const ValueKey('player-design-carousel'));
    await tester.drag(carousel, const Offset(240, 0));
    await tester.pumpAndSettle();
    expect(find.text('Classic Square'), findsOneWidget);
    expect(settings.playerDesign, PlayerDesign.current);
    await tester.runAsync(() async {
      final completed = Completer<void>();
      void onChange() {
        if (settings.playerDesign == PlayerDesign.classicSquare &&
            !completed.isCompleted) {
          completed.complete();
        }
      }

      settings.addListener(onChange);
      try {
        await tester.tap(find.text('Use this design'));
        await completed.future.timeout(const Duration(seconds: 3));
      } finally {
        settings.removeListener(onChange);
      }
    });
    await tester.pumpAndSettle();
    expect(settings.playerDesign, PlayerDesign.classicSquare);
    expect(find.text('Selected'), findsOneWidget);
    final stored = await tester.runAsync(() async {
      final reopened = SettingsService();
      await reopened.init();
      final design = reopened.playerDesign;
      reopened.dispose();
      return design;
    });
    expect(stored, PlayerDesign.classicSquare);
    Navigator.of(tester.element(carousel)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Player Design'));
    await tester.pumpAndSettle();
    expect(find.text('Selected'), findsOneWidget);
    expect(find.text('Classic Square'), findsOneWidget);
    await tester.drag(carousel, const Offset(-230, 0));
    await tester.pumpAndSettle();
    await tester.drag(carousel, const Offset(-230, 0));
    await tester.pumpAndSettle();
    expect(find.text('Reflect'), findsOneWidget);
    expect(settings.playerDesign, PlayerDesign.classicSquare);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Player Design does not curve or tilt when reduced motion is on',
      (tester) async {
    await phone(
        tester,
        const MediaQuery(
          data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
          child: PlayerDesignSettingsPage(),
        ));
    final side = tester.widget<Transform>(
        find.byKey(const ValueKey('player-design-card-classic_square')));
    expect(side.transform.isIdentity(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Live Liquid Now Playing switches looks but preserves controls',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final poster = File('${dir.path}/night-signals.png');
    await tester.runAsync(() async {
      await settings.setUseDynamicPlayerColors(false);
      await settings.setVisualizerArtworkGradient(false);
      final recorder = ui.PictureRecorder();
      const size = Size(490, 490);
      const PlayerDesignDemoCover().paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(490, 490);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await poster.writeAsBytes(bytes.buffer.asUint8List());
      } finally {
        image.dispose();
        picture.dispose();
      }
    });
    player.currentTrack = song.copyWith(albumCover: poster.path);
    player.updateTransport(playing: false);
    await phone(
        tester,
        Stack(children: [
          const SettingsScreen(),
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => showLiquidExpandedPlayer(context),
                child: const Text('Open Now Playing'),
              ),
            ),
          ),
        ]));
    await tester.runAsync(() async {
      final image = FileImage(poster);
      final context = tester.element(find.text('Open Now Playing'));
      await precacheImage(image, context).timeout(const Duration(seconds: 5));
      await precacheImage(ResizeImage.resizeIfNeeded(160, null, image), context)
          .timeout(const Duration(seconds: 5));
    });
    for (final design in [
      PlayerDesign.current,
      PlayerDesign.classicSquare,
      PlayerDesign.reflect
    ]) {
      await tester.runAsync(() => settings.setPlayerDesign(design));
      await tester.tap(find.text('Open Now Playing'));
      await tester.pumpAndSettle();
      expect(find.text('Night Signals'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byIcon(Icons.lyrics_outlined), findsOneWidget);
      expect(find.byIcon(Icons.queue_music), findsOneWidget);
      final square = find.byKey(ValueKey('liquid-square-art-${design.id}'));
      if (design == PlayerDesign.current) {
        expect(square, findsNothing);
      } else {
        expect(square, findsOneWidget);
        final size = tester.getSize(square);
        expect(size.width, closeTo(size.height, .01));
      }
      expect(find.byKey(const ValueKey('reflect-controls')),
          design == PlayerDesign.reflect ? findsOneWidget : findsNothing);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pumpAndSettle();
      expect(
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .where((widget) => widget.image != null),
          isNotEmpty);
      await capture(tester, 'BeatBoss-Now-Playing-${design.id}');
      final wrapper = find.byType(PlayerSwipeDismissWrapper);
      final outerClip = find.descendant(
        of: wrapper,
        matching: find.byWidgetPredicate((w) =>
            w is ClipRRect &&
            w.borderRadius ==
                const BorderRadius.vertical(
                  top: Radius.circular(LiquidGlassTheme.radiusLarge),
                )),
      );
      expect(tester.widget<ClipRRect>(outerClip).clipBehavior, Clip.none);
      final onset = tester.getTopLeft(outerClip);
      final gesture = await tester.startGesture(
          tester.getCenter(find.bySemanticsLabel('Close Now Playing')));
      await gesture.moveBy(const Offset(0, 24));
      await gesture.moveBy(const Offset(0, 14));
      await tester.pump();
      expect(tester.getTopLeft(outerClip).dy, greaterThan(onset.dy));
      expect(tester.widget<ClipRRect>(outerClip).clipBehavior, Clip.antiAlias);
      if (design == PlayerDesign.current) {
        await capture(tester, 'BeatBoss-Player-Drag-Onset');
        await gesture.moveBy(const Offset(0, 78));
        await tester.pump();
        await capture(tester, 'BeatBoss-Player-Held-Drag');
      }
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(outerClip), onset);
      expect(tester.widget<ClipRRect>(outerClip).clipBehavior, Clip.none);

      await tester.tap(find.byIcon(CupertinoIcons.play_fill));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close Now Playing'));
      await tester.pumpAndSettle();
    }
    expect(player.playPresses, 3);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Both Settings previews follow Recently Played, never the queue',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.viewPadding = const FakeViewPadding(top: 52, bottom: 24);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    final last = Track(
        id: 'last',
        title: 'Midnight Harbor',
        artist: 'Preview Test',
        albumCover: '${dir.path}/history-fixture.png',
        duration: 180);
    final older =
        Track(id: 'older', title: 'Other songs', artist: 'Preview Test');
    player.currentTrack = Track(
        id: 'queued', title: 'Queued, never played', artist: 'Preview Test');
    await t.runAsync(() async {
      await settings.setTheme('light');
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const PlayerDesignDemoCover().paint(canvas, const Size(490, 490));
      final picture = recorder.endRecording();
      final image = await picture.toImage(490, 490);
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File(last.albumCover!).writeAsBytes(data.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    });
    await phone(t, const SettingsScreen());
    await t.runAsync(() async {
      final ctx = t.element(find.text('Player Design'));
      final cover = FileImage(File(last.albumCover!));
      for (final width in [77, 179, 262, 312, 390]) {
        await precacheImage(ResizeImage.resizeIfNeeded(width, null, cover), ctx)
            .timeout(const Duration(seconds: 5));
      }
    });
    await t.tap(find.text('Theme & Colors'));
    await t.pumpAndSettle();
    expect(find.text(SettingsTrackPreview.example.title), findsNWidgets(2));
    await t.tap(find.text('Electric Blue'));
    await t.pumpAndSettle();
    expect(find.text(SettingsTrackPreview.example.title), findsOneWidget);
    expect(
        t.widget<SettingsPreviewCover>(find.byType(SettingsPreviewCover)).track,
        same(SettingsTrackPreview.example));
    final navigator =
        Navigator.of(t.element(find.text('LIQUID GLASS PREVIEW')));
    navigator.pop();
    await t.pumpAndSettle();
    navigator.pop();
    await t.pumpAndSettle();
    Future<void> verifyCoverPixels() async {
      final previewArt = find.descendant(
          of: find.byType(SettingsPreviewCover),
          matching: find.byType(RawImage));
      for (var i = 0; i < 5; i++) {
        if (t
            .widgetList<RawImage>(previewArt)
            .any((widget) => widget.image != null)) return;
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)));
        await t.pumpAndSettle();
      }
      expect(
          t
              .widgetList<RawImage>(previewArt)
              .any((widget) => widget.image != null),
          isTrue);
    }

    await t.tap(find.text('Player Design'));
    await t.pumpAndSettle();
    expect(find.text('Example: ${SettingsTrackPreview.example.title}'),
        findsOneWidget);
    expect(find.text('Queued, never played'), findsNothing);
    // Use the same history method AudioPlayerService calls for Recently Played.
    await t.runAsync(() async {
      await history.addPlayed(older);
      await history.addPlayed(last);
    });
    await t.pumpAndSettle();
    expect(find.text('Previewing Midnight Harbor'), findsOneWidget);
    expect(find.text('Other songs'), findsNothing);
    expect(
        t
            .widgetList<SettingsPreviewCover>(find.byType(SettingsPreviewCover))
            .every((cover) => identical(cover.track, last)),
        isTrue);
    await verifyCoverPixels();
    await capture(t, 'BeatBoss-History-Player-Design');
    Navigator.of(t.element(find.text('Previewing Midnight Harbor'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.text('Theme & Colors'));
    await t.pumpAndSettle();
    expect(find.text(last.title), findsNWidgets(2));
    await t.tap(find.text('Electric Blue'));
    await t.pumpAndSettle();
    expect(find.text(last.title), findsOneWidget);
    expect(find.text(last.artist), findsOneWidget);
    expect(
        t.widget<SettingsPreviewCover>(find.byType(SettingsPreviewCover)).track,
        last);
    expect(history.recentlyPlayed, [last, older]);
    expect(player.playPresses, 0);
    expect(player.currentTrack!.id, 'queued');
    await verifyCoverPixels();
    await capture(t, 'BeatBoss-History-Theme-Detail');
    expect(t.takeException(), isNull);
  });


  testWidgets('P04 theme switch discards an unconfirmed player choice', (t) async {
    await t.runAsync(() => history.addPlayed(song));
    await phone(t, const PlayerDesignSettingsPage());
    await t.tap(find.bySemanticsLabel('Preview Classic Square'));
    await t.pumpAndSettle();
    expect(find.text('Use this design'), findsOneWidget);
    await t.runAsync(() => settings.setUiStyle(AppUiStyle.aurora));
    await t.pumpAndSettle();
    expect(find.text('Selected'), findsOneWidget);
    expect(settings.playerDesign, PlayerDesign.current);
    await t.runAsync(() => settings.setUiStyle(AppUiStyle.liquid));
    await t.pumpAndSettle();
    expect(settings.playerDesign, PlayerDesign.current);
    expect(find.text('Selected'), findsOneWidget);
  });

  for (final style in AppUiStyle.values) {
    testWidgets('P05 design picker ${style.storageId}', (t) async {
      final poster = await renderVinylFixture(t);
      await t.runAsync(() async {
        await history.addPlayed(song.copyWith(albumCover: poster.path));
        await settings.setUiStyle(style);
      });
      for (final mode in ['dark', 'light', 'rtl']) {
        final rtl = mode == 'rtl';
        final size = rtl ? const Size(320, 640) : const Size(390, 844);
        await t.runAsync(() => settings.setTheme(mode == 'light' ? 'light' : 'dark'));
        await phone(t, Builder(builder: (context) => Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              disableAnimations: rtl,
              highContrast: rtl,
              textScaler: TextScaler.linear(rtl ? 1.4 : 1),
            ),
            child: PlayerDesignSettingsPage(key: ValueKey(mode)),
          ),
        )), size: size);
        await t.runAsync(() async {
          await precacheImage(FileImage(poster),
              t.element(find.byType(PlayerDesignSettingsPage))).timeout(const Duration(seconds: 5));
        });
        await t.pumpAndSettle();
        final covers = find.descendant(
          of: find.byType(SettingsPreviewCover),
          matching: find.byType(RawImage),
        );
        bool ready() => t.widgetList<RawImage>(covers).any(
          (image) => image.image != null &&
              (t.getCenter(find.byWidget(image)).dx - size.width / 2).abs() < 4,
        );
        for (var i = 0; i < 30 && !ready(); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await t.pump(const Duration(milliseconds: 30));
        }
        expect(ready(), isTrue, reason: 'Active card artwork: ${style.storageId} $mode');
        await t.pump(const Duration(milliseconds: 400));
        await t.pumpAndSettle();
        await capture(t, 'picker-${style.storageId}-$mode');
        final heading = find.text(rtl ? 'الغلاف الممتد' : 'Current');
        expect(heading, findsWidgets);
        expect(find.ancestor(of: heading, matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true &&
                w.properties.header == true)), findsOneWidget);
        if (rtl) {
          for (final name in ['المربّع الكلاسيكي', 'الغلاف الممتد', 'انعكاس', 'أسطوانة']) {
            expect(find.bySemanticsLabel('معاينة $name'), findsOneWidget);
          }
        }
        final button = find.text(rtl ? 'محدّد' : 'Selected', skipOffstage: false);
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        expect(button, findsOneWidget);
        final colors = AppTheme.previewPalette(style,
            Theme.of(t.element(button)).colorScheme, highContrast: rtl);
        final a = colors.action.computeLuminance();
        final b = colors.onAction.computeLuminance();
        expect((a > b ? a + .05 : b + .05) / (a > b ? b + .05 : a + .05),
            greaterThanOrEqualTo(4.5));
        if (rtl) {
          expect(colors.surface, colors.halo);
          expect(colors.action, colors.ink);
          expect(colors.onAction.computeLuminance() == colors.ink.computeLuminance(), isFalse);
          await capture(t, 'picker-${style.storageId}-actions');
          for (final name in ['المربّع الكلاسيكي', 'انعكاس', 'أسطوانة']) {
            final dot = find.bySemanticsLabel('معاينة $name');
            await t.ensureVisible(dot);
            await t.pumpAndSettle();
            await t.tap(dot);
            await t.pumpAndSettle();
            final apply = find.text('استخدم هذا التصميم', skipOffstage: false);
            await t.ensureVisible(apply);
            await t.pumpAndSettle();
            expect(find.text(name), findsOneWidget);
            expect(apply.hitTestable(), findsOneWidget);
            expect(settings.playerDesign, PlayerDesign.current);
            final index = ['المربّع الكلاسيكي', 'انعكاس', 'أسطوانة'].indexOf(name);
            await capture(t, 'draft-${style.storageId}-$index');
          }
        }
        expect(settings.playerDesign, PlayerDesign.current);
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('Vinyl is fourth, opt-in, uses history and persists on reopening',
      (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    final poster = await renderVinylFixture(t);
    await t.runAsync(
        () => history.addPlayed(song.copyWith(albumCover: poster.path)));
    await phone(t, const SettingsScreen());
    final ctx = t.element(find.text('Player Design'));
    await t.runAsync(() async {
      final image = FileImage(poster);
      await precacheImage(ResizeImage.resizeIfNeeded(118, null, image), ctx)
          .timeout(const Duration(seconds: 5));
    });
    await t.tap(find.text('Player Design'));
    await t.pumpAndSettle();
    expect(find.text('Current'), findsWidgets);
    final dots = ['Classic Square', 'Current', 'Reflect', 'Vinyl'];
    final positions = dots
        .map((name) => t.getCenter(find.bySemanticsLabel('Preview $name')).dx)
        .toList();
    expect(positions, orderedEquals([...positions]..sort()));
    await t.tap(find.bySemanticsLabel('Preview Vinyl'));
    await t.pumpAndSettle();
    final preview = find.byType(VinylDesignPreview);
    expect(preview, findsOneWidget);
    final previewCover =
        find.descendant(of: preview, matching: find.byType(RawImage));
    expect(t.widget<RawImage>(previewCover).image, isNotNull);
    expect(find.text('Previewing Night Signals'), findsOneWidget);
    expect(settings.playerDesign, PlayerDesign.current);
    await capture(t, 'BeatBoss-Vinyl-Production-Settings');
    await t.runAsync(() async {
      await t.tap(find.text('Use this design'));
      await Hive.box('beatboss_settings').flush();
    });
    await t.pumpAndSettle();
    expect(settings.playerDesign, PlayerDesign.vinyl);
    expect(player.playPresses, 0);
    await t.runAsync(() async {
      final restored = SettingsService();
      await restored.init();
      expect(restored.playerDesign, PlayerDesign.vinyl);
      restored.dispose();
    });
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Player Design'));
    await t.pumpAndSettle();
    expect(find.text('Vinyl'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('P07 focus layouts $mode', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final poster = await renderVinylFixture(t);
      final track = song.copyWith(albumCover: poster.path);
      await t.runAsync(() async {
        await settings.setTheme(mode);
        await settings.setUseDynamicPlayerColors(false);
        await settings.setVisualizerArtworkGradient(false);
        await settings.setVisualizerStyle('particleOrb');
        await history.addPlayed(track);
      });
      player.currentTrack = track;
      player.updateTransport(playing: false);
      await phone(t, const PlayerDesignSettingsPage());
      const choices = [PlayerDesign.visualizer, PlayerDesign.lyricsFocus];
      for (final design in choices) {
        final label = playerDesignNames[design.index];
        await t.tap(find.bySemanticsLabel('Preview $label'));
        await t.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(find.byWidgetPredicate((w) => w is FocusPanel &&
            w.design == design && w.preview), findsOneWidget);
        expect(settings.playerDesign, PlayerDesign.current);
        await capture(t, 'focus-${design.id}-$mode-preview');
      }
      expect(player.lyricSeek, isNull);
      await phone(t, Builder(builder: (ctx) => TextButton(
        onPressed: () => showLiquidExpandedPlayer(ctx), child: const Text('Open player'))));
      await t.tap(find.text('Open player'));
      await t.pumpAndSettle();
      await t.runAsync(() => settings.setPlayerDesign(PlayerDesign.visualizer));
      await t.pumpAndSettle();
      expect(find.byType(ParticleOrbVisualizer), findsOneWidget);
      expect(t.widget<ParticleOrbVisualizer>(find.byType(ParticleOrbVisualizer)).lightSurface,
          mode == 'light');
      await capture(t, 'focus-visualizer-$mode-live');
      player.updateTransport(playing: true);
      await t.pump();
      expect(t.widget<AudioVisualizerView>(find.byType(AudioVisualizerView)).preview, isFalse);
      await t.pump(const Duration(milliseconds: 200));
      player.updateTransport(playing: false);
      await t.pumpAndSettle();
      await t.runAsync(() => settings.setVisualizerStyle('off'));
      await t.pumpAndSettle();
      expect(find.text('Visualizer off'), findsOneWidget);
      await t.runAsync(() => settings.setPlayerDesign(PlayerDesign.lyricsFocus));
      await t.pumpAndSettle();
      expect(find.text('No lyrics available'), findsOneWidget);
      player.isFetchingLyrics = true;
      player.updateTransport(playing: false);
      await t.pump();
      expect(find.text('Loading lyrics…'), findsOneWidget);
      player.isFetchingLyrics = false;
      player.lyrics = [
        LyricLine(timestamp: const Duration(seconds: 95), text: 'The city falls quiet'),
        LyricLine(timestamp: const Duration(seconds: 100), text: 'We follow the last light'),
        LyricLine(timestamp: const Duration(seconds: 108), text: 'Past the river bend'),
      ];
      player.currentLyricIndex = 1;
      player.updateTransport(playing: false);
      await t.pumpAndSettle();
      await capture(t, 'focus-lyrics_focus-$mode-live');
      expect(player.positionNotifier.value.inSeconds, 102);
      expect(player.currentTrack, same(track));
      expect([player.playPresses, player.nextPresses, player.previousPresses], [0, 0, 0]);
      await t.tap(find.text('Past the river bend'));
      expect(player.lyricSeek, 2);
      player.lyricSeek = null;
      player.lyrics = [LyricLine(timestamp: Duration.zero, text: 'Untimed')];
      player.currentLyricIndex = -1;
      player.updateTransport(playing: false);
      await t.pumpAndSettle();
      await t.tap(find.text('Untimed'));
      expect(player.lyricSeek, isNull);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  test('P07 focus profile IDs round trip without overwriting another style', () async {
    await settings.setPlayerDesign(PlayerDesign.visualizer);
    await settings.setUiStyle(AppUiStyle.aurora);
    await settings.setPlayerDesign(PlayerDesign.lyricsFocus);
    await settings.reloadFromStorage();
    expect(settings.playerDesign, PlayerDesign.lyricsFocus);
    await settings.setUiStyle(AppUiStyle.liquid);
    expect(settings.playerDesign, PlayerDesign.visualizer);
  });

  test('P07 sleeve design persistence is independent per theme', () async {
    await settings.setPlayerDesign(PlayerDesign.cassette);
    await settings.setUiStyle(AppUiStyle.aurora);
    expect(settings.playerDesign, PlayerDesign.current);
    await settings.setPlayerDesign(PlayerDesign.minimal);
    await settings.reloadFromStorage();
    expect(settings.playerDesign, PlayerDesign.minimal);
    await settings.setUiStyle(AppUiStyle.liquid);
    expect(settings.playerDesign, PlayerDesign.cassette);
    expect(PlayerDesign.fromStorage('future'), PlayerDesign.current);
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('P07 sleeve live switch and previews $mode', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      t.view.padding = const FakeViewPadding(top: 52, bottom: 24);
      t.view.viewPadding = const FakeViewPadding(top: 52, bottom: 24);
      addTearDown(t.view.reset);
      final poster = await renderVinylFixture(t);
      final track = song.copyWith(albumCover: poster.path);
      await t.runAsync(() async {
        await settings.setTheme(mode);
        await settings.setUseDynamicPlayerColors(false);
        await settings.setVisualizerArtworkGradient(false);
        await history.addPlayed(track);
      });
      player.currentTrack = track;
      player.updateTransport(playing: false);
      await phone(t, const PlayerDesignSettingsPage());
      Future<void> waitForArt(Finder sleeve) async {
        final image = find.descendant(of: sleeve, matching: find.byType(RawImage));
        bool ready() => t.widgetList<RawImage>(image).any((w) => w.image != null);
        for (var i = 0; i < 35 && !ready(); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
          await t.pump(const Duration(milliseconds: 30));
        }
        expect(ready(), isTrue);
        await t.pump(const Duration(milliseconds: 450));
        await t.pumpAndSettle();
      }
      Finder sleeveFor(PlayerDesign d) => find.byWidgetPredicate(
          (w) => w is PlayerSleeve && w.design == d);
      const choices = [PlayerDesign.minimal, PlayerDesign.cassette];
      for (final d in choices) {
        final name = playerDesignNames[d.index];
        await t.tap(find.bySemanticsLabel('Preview $name'));
        await t.pumpAndSettle();
        expect(find.text(name), findsOneWidget);
        await waitForArt(sleeveFor(d));
        expect(settings.playerDesign, PlayerDesign.current);
        await capture(t, 'sleeve-${d.id}-$mode-preview');
      }
      await phone(t, Builder(builder: (ctx) => TextButton(
        onPressed: () => showLiquidExpandedPlayer(ctx), child: const Text('Open player'))));
      await t.tap(find.text('Open player'));
      await t.pumpAndSettle();
      for (final d in choices) {
        await t.runAsync(() => settings.setPlayerDesign(d));
        await t.pumpAndSettle();
        final sleeve = sleeveFor(d);
        expect(sleeve, findsOneWidget);
        await waitForArt(sleeve);
        expect(find.text('Night Signals'), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.play_fill), findsOneWidget);
        expect(find.byIcon(Icons.queue_music), findsOneWidget);
        expect(player.currentTrack, same(track));
        expect(player.positionNotifier.value.inSeconds, 102);
        expect([player.playPresses, player.nextPresses, player.previousPresses], [0, 0, 0]);
        await capture(t, 'sleeve-${d.id}-$mode-live');
      }
      final reels = find.descendant(of: sleeveFor(PlayerDesign.cassette),
          matching: find.byType(RotationTransition));
      expect(reels, findsNWidgets(2));
      double phase() => t.widget<RotationTransition>(reels.first).turns.value;
      player.updateTransport(playing: true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 620));
      expect(phase(), greaterThan(0));
      player.updateTransport(playing: false);
      await t.pumpAndSettle();
      final stopped = phase();
      await t.pump(const Duration(milliseconds: 400));
      expect(phase(), stopped);
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      player.updateTransport(playing: true);
      await t.pump();
      final reduced = phase();
      await t.pump(const Duration(milliseconds: 600));
      expect(phase(), reduced);
      await t.runAsync(() => settings.setPlayerDesign(PlayerDesign.minimal));
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));
      expect(sleeveFor(PlayerDesign.minimal), findsOneWidget);
      expect(player.isPlaying, isTrue);
      expect(player.currentTrack, same(track));
      expect(player.positionNotifier.value.inSeconds, 102);
      expect([player.playPresses, player.nextPresses, player.previousPresses], [0, 0, 0]);
      await t.tap(find.byIcon(CupertinoIcons.pause_fill));
      expect(player.playPresses, 1);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Live Vinyl uses track artwork and transport in both appearances',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.viewPadding = const FakeViewPadding(top: 52, bottom: 24);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    final poster = await renderVinylFixture(t);
    await t.runAsync(() async {
      await settings.setPlayerDesign(PlayerDesign.vinyl);
      await settings.setUseDynamicPlayerColors(true);
      await settings.setVisualizerArtworkGradient(false);
    });
    player.currentTrack = song.copyWith(albumCover: poster.path);
    player.updateTransport(playing: false);
    await phone(
        t,
        Builder(
            builder: (context) => TextButton(
                  onPressed: () => showLiquidExpandedPlayer(context),
                  child: const Text('Open Now Playing'),
                )));
    final appContext = t.element(find.text('Open Now Playing'));
    final image = FileImage(poster);
    final service = appContext.read<ArtworkPaletteService>();
    await t.runAsync(() async {
      for (final brightness in Brightness.values) {
        expect(await service.schemeFor(poster.path, brightness), isNotNull);
      }
      await precacheImage(
              ResizeImage.resizeIfNeeded(118, null, image), appContext)
          .timeout(const Duration(seconds: 5));
    });
    await t.tap(find.text('Open Now Playing'));
    await t.pumpAndSettle();
    final vinyl = find.byType(NowPlayingVinyl);
    final rotation =
        find.descendant(of: vinyl, matching: find.byType(RotationTransition));
    double turns() => t.widget<RotationTransition>(rotation).turns.value;
    expect(vinyl, findsOneWidget);
    expect(find.text('Night Signals'), findsOneWidget);
    expect(find.text('Studio Demo'), findsOneWidget);
    expect(find.byIcon(Icons.lyrics_outlined), findsOneWidget);
    expect(find.byIcon(Icons.queue_music), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    final cover = find.descendant(of: vinyl, matching: find.byType(RawImage));
    expect(t.widget<RawImage>(cover).image, isNotNull);
    expect(turns(), 0);
    await t.tap(find.byIcon(CupertinoIcons.play_fill));
    expect(player.playPresses, 1);
    player.updateTransport(playing: true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 560));
    expect(find.byIcon(CupertinoIcons.pause_fill), findsOneWidget);
    expect(turns(), greaterThan(0));
    for (final (value, brightness, imageName) in [
      ('dark', Brightness.dark, 'BeatBoss-Vinyl-Production-Dark'),
      ('light', Brightness.light, 'BeatBoss-Vinyl-Production-Light'),
    ]) {
      await t.runAsync(() => settings.setTheme(value));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      final scheme =
          await t.runAsync(() => service.schemeFor(poster.path, brightness));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      final gradient =
          vinylBackdrop(brightness == Brightness.dark, scheme!.primary);
      expect(
          find.byWidgetPredicate((widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient == gradient),
          findsOneWidget);
      await capture(t, imageName);
    }
    await t.tap(find.byIcon(CupertinoIcons.pause_fill));
    expect(player.playPresses, 2);
    player.updateTransport(playing: false);
    await t.pumpAndSettle();
    final pausedAt = turns();
    await t.pump(const Duration(milliseconds: 550));
    expect(turns(), pausedAt);
    await t.tap(find.byIcon(CupertinoIcons.forward_fill));
    await t.tap(find.byIcon(CupertinoIcons.backward_fill));
    expect(player.nextPresses, 1);
    expect(player.previousPresses, 1);
    await t.drag(vinyl, const Offset(-220, 0));
    await t.pumpAndSettle();
    expect(player.nextPresses, 2);
    final clip = find.descendant(
      of: find.byType(PlayerSwipeDismissWrapper),
      matching: find.byWidgetPredicate((w) =>
          w is ClipRRect &&
          w.borderRadius ==
              const BorderRadius.vertical(
                  top: Radius.circular(LiquidGlassTheme.radiusLarge))),
    );
    final drag = await t
        .startGesture(t.getCenter(find.bySemanticsLabel('Close Now Playing')));
    await drag.moveBy(const Offset(0, 24));
    await drag.moveBy(const Offset(0, 14));
    await t.pump();
    expect(t.widget<ClipRRect>(clip).clipBehavior, Clip.antiAlias);
    await drag.cancel();
    await t.pumpAndSettle();
    final slider = t.getRect(find.byType(Slider));
    await t.tapAt(Offset(slider.right - 42, slider.center.dy));
    await t.pumpAndSettle();
    expect(player.positionNotifier.value.inSeconds, greaterThan(102));
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    player.updateTransport(playing: true);
    await t.pump();
    final reducedAt = turns();
    await t.pump(const Duration(milliseconds: 550));
    expect(turns(), reducedAt);
    await t.tap(find.bySemanticsLabel('Close Now Playing'));
    await t.pumpAndSettle();
    expect(vinyl, findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Live Reflect keeps the preview backdrop in Light and Dark',
      (t) async {
    final useTestShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = useTestShadows);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.viewPadding = const FakeViewPadding(top: 52, bottom: 24);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final poster = await renderVinylFixture(t);
    final track = song.copyWith(albumCover: poster.path, duration: 240);
    player.currentTrack = track;
    player.updateTransport(playing: false);
    await t.runAsync(() async {
      await history.addPlayed(track);
      await settings.setPlayerDesign(PlayerDesign.reflect);
      await settings.setUseDynamicPlayerColors(true);
      await settings.setVisualizerCoverPalette(false);
      // Even with a shared animated preset enabled, Reflect stays as previewed.
      await settings.selectVisualizerBackdrop('mesh');
    });
    await phone(
        t,
        Builder(
            builder: (context) => Column(children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const PlayerDesignSettingsPage())),
                    child: const Text('Open Player Design'),
                  ),
                  TextButton(
                    onPressed: () => showLiquidExpandedPlayer(context),
                    child: const Text('Open Now Playing'),
                  ),
                ])));
    final context = t.element(find.text('Open Now Playing'));
    await t.runAsync(() async {
      final image = FileImage(poster);
      for (final width in [160, 262, 390, null]) {
        await precacheImage(
                ResizeImage.resizeIfNeeded(width, null, image), context)
            .timeout(const Duration(seconds: 5));
      }
      final palette = context.read<ArtworkPaletteService>();
      for (final brightness in Brightness.values) {
        expect(await palette.schemeFor(poster.path, brightness), isNotNull);
      }
    });
    Future<List<List<int>>> readBackdrop(Finder region) async {
      final root = t.renderObject<RenderRepaintBoundary>(find
          .descendant(of: region, matching: find.byType(RepaintBoundary))
          .first);
      final coords = [
        const Offset(.12, .18),
        const Offset(.88, .36),
        const Offset(.12, .53),
        const Offset(.06, .87),
        const Offset(.18, .94)
      ]
          .map((p) => Offset(p.dx * root.size.width, p.dy * root.size.height))
          .toList();
      return (await t.runAsync(() async {
        final image = await root.toImage(pixelRatio: 2);
        try {
          final rgba =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          return [
            for (final p in coords)
              [
                for (var channel = 0; channel < 3; channel++)
                  rgba.getUint8(
                      ((p.dy * 2).round() * image.width + (p.dx * 2).round()) *
                              4 +
                          channel)
              ]
          ];
        } finally {
          image.dispose();
        }
      }))!;
    }

    final brightnessSamples = <String, List<List<int>>>{};
    for (final appearance in ['Light', 'Dark']) {
      await t.runAsync(() => settings.setTheme(appearance.toLowerCase()));
      await t.pumpAndSettle();
      await t.tap(find.text('Open Player Design'));
      await t.pumpAndSettle();
      expect(find.text('Previewing Night Signals'), findsOneWidget);
      final backdrop = find.byType(ReflectArtworkBackdrop);
      expect(t.widget<ReflectArtworkBackdrop>(backdrop).imageUrl, poster.path);
      final preview = await readBackdrop(backdrop);
      await capture(t, 'Reflect-$appearance-Preview');
      Navigator.of(t.element(find.text('Player Design'))).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Open Now Playing'));
      await t.pumpAndSettle();
      final live = await readBackdrop(backdrop);
      await capture(t, 'Reflect-$appearance-Now-Playing');
      expect(t.widget<ReflectArtworkBackdrop>(backdrop).imageUrl, poster.path);
      expect(find.byType(ActualShaderBackdrop), findsNothing);
      expect(find.byType(ReflectControlsPanel), findsOneWidget);
      expect(t.widget<Icon>(find.byIcon(CupertinoIcons.play_fill)).color,
          reflectAccent(appearance == 'Dark'));
      expect(t.widget<Icon>(find.byIcon(CupertinoIcons.forward_fill)).color,
          reflectForeground(appearance == 'Dark'));
      for (var point = 0; point < preview.length; point++) {
        for (var channel = 0; channel < 3; channel++) {
          expect(preview[point][channel], closeTo(live[point][channel], 12),
              reason: '$appearance sample $point: preview $preview live $live');
        }
      }
      brightnessSamples[appearance] = live;
      Navigator.of(t.element(find.byType(PlayerSwipeDismissWrapper))).pop();
      await t.pumpAndSettle();
    }
    expect(brightnessSamples['Light']!.last.first,
        greaterThan(brightnessSamples['Dark']!.last.first + 120));
    expect(t.takeException(), isNull);
  });

  testWidgets('Other design previews use the active appearance', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.viewPadding = const FakeViewPadding(top: 52, bottom: 24);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    final useTestShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = useTestShadows);
    final poster = await renderVinylFixture(t);
    await t.runAsync(() async {
      await history.addPlayed(song.copyWith(albumCover: poster.path));
      await settings.setUseDynamicPlayerColors(true);
      await settings.setVisualizerArtworkGradient(false);
    });
    await phone(
        t,
        Builder(
            builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const PlayerDesignSettingsPage())),
                  child: const Text('Open Player Design'),
                )));
    final ctx = t.element(find.text('Open Player Design'));
    await t.runAsync(() async {
      final image = FileImage(poster);
      for (final width in [118, 262, 312, 390]) {
        await precacheImage(ResizeImage.resizeIfNeeded(width, null, image), ctx)
            .timeout(const Duration(seconds: 5));
      }
    });
    await t.tap(find.text('Open Player Design'));
    await t.pumpAndSettle();
    for (final brightness in Brightness.values) {
      final dark = brightness == Brightness.dark;
      await t.runAsync(() => settings.setTheme(dark ? 'dark' : 'light'));
      await t.pumpAndSettle();
      for (final (label, id) in [
        ('Classic Square', 'classic_square'),
        ('Current', 'current'),
        ('Vinyl', 'vinyl')
      ]) {
        await t.tap(find.bySemanticsLabel('Preview $label'));
        await t.pumpAndSettle();
        final card = find.byKey(ValueKey('player-design-card-$id'));
        final art = find.descendant(of: card, matching: find.byType(RawImage));
        expect(t.widget<RawImage>(art).image, isNotNull);
        if (id == 'vinyl') {
          final expected = vinylBackdrop(dark, null);
          expect(
              find.descendant(
                  of: card,
                  matching: find.byWidgetPredicate((w) =>
                      w is DecoratedBox &&
                      w.decoration is BoxDecoration &&
                      (w.decoration as BoxDecoration).gradient == expected)),
              findsOneWidget);
        } else {
          expect(
              find.descendant(
                  of: card,
                  matching: find.byWidgetPredicate((w) =>
                      w is ColoredBox &&
                      w.color == LiquidGlassTheme.scaffoldBackground(dark))),
              findsOneWidget);
          final title =
              find.descendant(of: card, matching: find.text(song.title));
          expect(t.widget<Text>(title).style!.color,
              dark ? Colors.white : Colors.black);
        }
        await capture(t, 'Design-$id-${dark ? 'Dark' : 'Light'}');
      }
    }
    expect(player.playPresses, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('P11 lyrics overlay follows real timing without changing playback',
      (t) async {
    const window = MethodChannel('window_manager');
    messenger.setMockMethodCallHandler(window, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(window, null));
    await t.runAsync(() async {
      await settings.hideVisualizerBackdrop();
      await settings.setVisualizerStyle('particleOrb');
    });
    player.currentTrack = song;
    player.lyrics = [
      LyricLine(timestamp: Duration.zero, text: 'Untimed'),
      LyricLine(timestamp: const Duration(seconds: 1), text: 'First light'),
      LyricLine(timestamp: const Duration(seconds: 4), text: 'Second light'),
    ];
    player.currentLyricIndex = 1;
    player.updateTransport(playing: true);
    await phone(t, const VisualizerScreen(), settle: false);
    expect(find.text('First light'), findsNothing);
    await t.runAsync(() async {
      final done = Completer<void>();
      void changed() {
        if (settings.visualizerLyrics && !done.isCompleted) done.complete();
      }
      settings.addListener(changed);
      try {
        await t.tap(find.byKey(const ValueKey('visualizer-lyrics-toggle')));
        await done.future.timeout(const Duration(seconds: 4));
      } finally {
        settings.removeListener(changed);
      }
    });
    await t.pump();
    expect(find.text('First light'), findsOneWidget);
    player.currentLyricIndex = 2;
    player.updateTransport(playing: true);
    await t.pump();
    expect(find.text('Second light'), findsOneWidget);
    player.currentLyricIndex = 0;
    player.updateTransport(playing: true);
    await t.pump();
    expect(find.text('Untimed'), findsNothing);
    expect(find.text('No synced line right now'), findsOneWidget);
    expect(player.lyricSeek, isNull);
    expect(player.playPresses, 0);
    await t.pumpWidget(const SizedBox.shrink());
    await t.runAsync(() async {
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.visualizerLyrics, isFalse);
      await settings.setUiStyle(AppUiStyle.liquid);
      await settings.reloadFromStorage();
      expect(settings.visualizerLyrics, isTrue);
    });
  });

  testWidgets('P11 lifecycle fullscreen respects reduced motion and keeps exit accessible',
      (t) async {
    const window = MethodChannel('window_manager');
    messenger.setMockMethodCallHandler(window, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(window, null));
    final reduced = ValueNotifier(false);
    addTearDown(reduced.dispose);
    final feed = StreamController<PcmFrame>.broadcast();
    player.pcmStream = feed.stream;
    addTearDown(feed.close);
    await t.runAsync(() async {
      await settings.hideVisualizerBackdrop();
      await settings.setVisualizerStyle('particleOrb');
      await settings.setVisualizerOrbBend(true);
    });
    player.currentTrack = song;
    player.updateTransport(playing: true);
    await phone(t, ValueListenableBuilder<bool>(
      valueListenable: reduced,
      builder: (context, value, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: value),
        child: child!,
      ),
      child: const VisualizerScreen(),
    ), settle: false);
    final orb = find.byType(ParticleOrbVisualizer);
    expect(feed.hasListener, isTrue);
    expect(t.widget<ParticleOrbVisualizer>(orb).mode, ParticleOrbMode.playing);
    reduced.value = true;
    await t.pump();
    await t.pump(const Duration(seconds: 6));
    expect(feed.hasListener, isFalse);
    expect(t.widget<ParticleOrbVisualizer>(orb).mode, ParticleOrbMode.idle);
    expect(TickerMode.of(t.element(orb)), isFalse);
    final close = find.byIcon(Icons.keyboard_arrow_down_rounded);
    expect(close.hitTestable(), findsOneWidget);
    expect(player.isPlaying, isTrue);
    expect(player.playPresses, 0);
    expect(settings.visualizerStyle, 'particleOrb');
    expect(settings.visualizerOrbBend, isTrue);
    reduced.value = false;
    await t.pump();
    expect(feed.hasListener, isTrue);
    expect(t.widget<ParticleOrbVisualizer>(orb).mode, ParticleOrbMode.playing);
    await t.pump(const Duration(seconds: 6));
    expect(close.hitTestable(), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    expect(feed.hasListener, isFalse);
  });


  testWidgets('Visualizer None removes only the backdrop and persists',
      (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetDevicePixelRatio);
    const window = MethodChannel('window_manager');
    messenger.setMockMethodCallHandler(window, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(window, null));
    await t.runAsync(() async {
      await settings.selectVisualizerBackdrop('mesh');
      await settings.setVisualizerCoverPalette(false);
    });
    player.currentTrack = song;
    player.updateTransport(playing: true);
    await phone(t, const VisualizerScreen(), settle: false);
    Future<void> tick() async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
    }

    await tick();
    final orb = find.byType(ParticleOrbVisualizer);
    final orbState = t.state(orb);
    expect(t.widget<ParticleOrbVisualizer>(orb).mode, ParticleOrbMode.playing);
    expect(
        t.widget<ActualShaderBackdrop>(find.byType(ActualShaderBackdrop)).style,
        VisualizerBackdropStyle.mesh);
    await t.runAsync(() => t.tap(find.byTooltip('Background style')));
    await tick();
    expect(find.text('None'), findsOneWidget);
    await capture(t, 'Visualizer-Background-Menu');
    Future<void> choose(String label, {required bool expectPlain}) async {
      final completed = Completer<void>();
      void onChange() {
        if (!completed.isCompleted &&
            settings.visualizerPlainBackdrop == expectPlain) {
          completed.complete();
        }
      }

      settings.addListener(onChange);
      try {
        final item = find.ancestor(
            of: find.text(label),
            matching: find.byType(CheckedPopupMenuItem<String>));
        await t.tap(item);
        // Let the popup's navigation callback start the settings write before
        // allowing its real, asynchronous storage work to finish.
        await tick();
        for (var attempt = 0;
            attempt < 6 && !completed.isCompleted;
            attempt++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 40)));
          await tick();
        }
        expect(completed.isCompleted, isTrue);
      } finally {
        settings.removeListener(onChange);
      }
    }

    await choose('None', expectPlain: true);
    final plain = find.byKey(const ValueKey('visualizer-plain-backdrop'));
    expect(t.widget<ColoredBox>(plain).color, const Color(0xFF090A0F));
    expect(find.byType(ActualShaderBackdrop), findsNothing);
    expect(find.byType(VisualizerArtworkBackdrop), findsNothing);
    expect(t.state(orb), same(orbState));
    expect(t.widget<ParticleOrbVisualizer>(orb).mode, ParticleOrbMode.playing);
    expect(player.playPresses, 0);
    expect(settings.visualizerBackdropStyle, 'mesh');
    expect(settings.visualizerArtworkGradient, isTrue);
    await capture(t, 'Visualizer-None');
    await t.runAsync(() async {
      final restored = SettingsService();
      await restored.init();
      expect(restored.visualizerPlainBackdrop, isTrue);
      restored.dispose();
    });
    await t.runAsync(() => t.tap(find.byTooltip('Background style')));
    await tick();
    final checked = find.ancestor(
        of: find.text('None'),
        matching: find.byType(CheckedPopupMenuItem<String>));
    expect(t.widget<CheckedPopupMenuItem<String>>(checked).checked, isTrue);
    await choose('Mesh', expectPlain: false);
    expect(plain, findsNothing);
    expect(settings.visualizerPlainBackdrop, isFalse);
    expect(
        t.widget<ActualShaderBackdrop>(find.byType(ActualShaderBackdrop)).style,
        VisualizerBackdropStyle.mesh);
    expect(t.state(orb), same(orbState));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
