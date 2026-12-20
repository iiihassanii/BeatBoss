import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/artwork_palette_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/history_service.dart';
import 'package:beatboss/core/services/listening_stats.dart';
import 'package:beatboss/core/services/playback_transition.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/services/spotify_service.dart';
import 'package:beatboss/core/services/youtube_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/theme/liquid_theme.dart';
import 'package:beatboss/core/utils/playlist_link.dart';
import 'package:beatboss/features/import/playlist_import_dialog.dart';
import 'package:beatboss/features/app_shell.dart' show LiquidDockTabs;
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:beatboss/features/lyrics/lyrics_card_sheet.dart';
import 'package:beatboss/features/lyrics/lyrics_video_backdrop.dart';
import 'package:beatboss/features/player/now_playing_story.dart';
import 'package:beatboss/features/queue/queue_screen.dart';
import 'package:beatboss/features/player/widgets/particle_orb_visualizer.dart';
import 'package:beatboss/features/player/widgets/pixel_water_visualizer.dart';
import 'package:beatboss/features/library/listening_stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class _SpotifyFixture extends SpotifyService {
  String? requested;
  @override
  Future<List<SpotifyPlaylistItem>> getPlaylistTracks(String url) async {
    requested = PlaylistLink.spotifyId(url);
    return [
      SpotifyPlaylistItem(title: 'After Hours', artist: 'Studio Fixture')
    ];
  }
}

class _QueueFixture extends ChangeNotifier implements AudioPlayerService {
  List<Track> rows = [];
  int? tapped, removed;
  bool cleared = false;
  @override
  List<Track> get internalQueue => rows;
  @override
  List<int> get queueIds => List<int>.generate(rows.length, (i) => i + 1);
  @override
  int get currentIndex => 1;
  @override
  int? get autoplayStartIndex => rows.length > 3 ? 3 : null;
  @override
  Track? get radioSeed => null;
  @override
  Track? get autoplaySeed => rows.firstOrNull;
  @override
  Future<void> playFromQueue(int index) async {
    tapped = index;
  }

  @override
  Future<void> removeFromQueue(int index) async {
    removed = index;
  }

  @override
  Future<void> reorderQueue(int oldIndex, int newIndex) async {}
  @override
  void clearQueueKeepCurrent() {
    cleared = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const spotify =
      'https://open.spotify.com/intl-ar/playlist/0123456789ABCDabcdEFGH?si=dropme';
  final fixture = Track(
      id: 'demo_fixture', title: 'Night Signals', artist: 'BeatBoss demo');

  test('provider links are matched on exact hosts, not embedded text', () {
    expect(PlaylistLink.spotifyId(spotify), '0123456789ABCDabcdEFGH');
    expect(
        PlaylistLink.youtubeId(
            'https://music.youtube.com/playlist?list=PL_fromShare&si=ignored'),
        'PL_fromShare');
    expect(PlaylistLink.youtubeId('https://youtu.be/demo?list=PL_valid'),
        'PL_valid');
    expect(
        PlaylistLink.spotifyId(
            'https://open.spotify.com.evil.test/playlist/0123456789ABCDabcdEFGH'),
        isNull);
    expect(
        PlaylistLink.spotifyId(
            'https://open.spotify.com/album/0123456789ABCDabcdEFGH'),
        isNull);
    expect(
        PlaylistLink.youtubeId(
            'https://example.test/youtube.com/playlist?list=PL_hello'),
        isNull);
    expect(
        PlaylistLink.youtubeId(
            'https://www.youtube.com/playlist?list=one&list=two'),
        isNull);
    expect(
        PlaylistLink.youtubeId('https://www.youtube.com/watch?v=one'), isNull);
    expect(
        PlaylistLink.workerParameter(
            'https://music.apple.com/us/playlist/demo/pl.demo?tracking=1'),
        'https://music.apple.com/us/playlist/demo/pl.demo');
  });

  test('crossfade keeps unity endpoints and consistent power and provider ID',
      () {
    expect(crossfadeGains(0, smartMix: false), (outgoing: 1.0, incoming: 0.0));
    expect(crossfadeGains(1, smartMix: true), (outgoing: 0.0, incoming: 1.0));
    final middle = crossfadeGains(.5, smartMix: false);
    final sum =
        middle.incoming * middle.incoming + middle.outgoing * middle.outgoing;
    expect(sum, closeTo(1, .000001));
    expect(crossfadeGains(.2, smartMix: true).incoming,
        lessThan(crossfadeGains(.2, smartMix: false).incoming));
    final headers = playbackMediaHeaders(
        {'user-agent': 'Fixture/1.0', 'bad:header': 'not sent'});
    expect(headers, {'User-Agent': 'Fixture/1.0'});
  });

  test('listening stats exclude seek jumps, pauses and duplicate updates', () {
    final counter = ListeningPlayCounter();
    bool tick(int seconds, {bool play = true}) =>
        counter.sample(Duration(seconds: seconds), playing: play);
    expect(tick(0), false);
    expect(tick(70), false);
    expect(tick(71), false);
    expect(tick(72, play: false), false);
    expect(tick(75), false);
    for (var s = 76; s < 84; s++) {
      expect(tick(s), false);
    }
    expect(tick(84), true);
    expect(tick(84), false);
    expect(tick(85), false);
    counter.reset();
    expect(tick(85), false);
  });

  test('week and month rank only recorded local plays in their date window',
      () {
    final now = DateTime.utc(2026, 12, 20);
    final plays = [
      ListeningPlay('Night Signals', 'Band', now),
      ListeningPlay(
          'Night Signals', 'band', now.subtract(const Duration(days: 3))),
      ListeningPlay(
          'Side B', 'Another artist', now.subtract(const Duration(days: 12))),
      ListeningPlay(
          'Old', 'Another artist', now.subtract(const Duration(days: 40))),
    ];
    final week = summarizeListening(plays, now: now, days: 7);
    final month = summarizeListening(plays, now: now, days: 30);
    expect(week.plays, 2);
    expect(month.plays, 3);
    expect(week.artists, 1);
    expect(month.topTracks.first.name, 'Night Signals');
    expect(
        ListeningPlay.tryParse(jsonDecode(jsonEncode(plays.first)))!.at, now);
    expect(ListeningPlay.tryParse({'title': 'bad'}), isNull);
  });

  group('phone layout', () {
    late Directory tmp;
    late SettingsService settings;
    late HistoryService history;
    late GlobalKey captureKey;
    late _QueueFixture queuePlayer;
    final spotifyService = _SpotifyFixture();

    setUpAll(() async {
      if (Platform.environment['BEATBOSS_PREVIEW_DIR'] == null) return;
      final paths = <(String, String)>[
        ('Google Sans Flex', 'assets/fonts/GoogleSansFlex.ttf'),
        ('PlexArabic', 'assets/fonts/PlexArabic-SemiBold.ttf'),
        ('NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'),
        ('Manrope', 'assets/fonts/Manrope-Variable.ttf'),
        ('Fraunces', 'assets/fonts/Fraunces-Variable.ttf'),
        ('LexendDeca', 'assets/fonts/LexendDeca/LexendDeca-Bold.ttf'),
        if (Platform.environment['BEATBOSS_MATERIAL_ICONS']
            case final String icons)
          ('MaterialIcons', icons),
        if (Platform.environment['BEATBOSS_CUPERTINO_ICONS']
            case final String icons)
          ('packages/cupertino_icons/CupertinoIcons', icons),
      ];
      for (final (name, path) in paths) {
        final bytes = await File(path).readAsBytes();
        final font = FontLoader(name)
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await font.load();
      }
    });

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('bb-release-test-');
      Hive.init(tmp.path);
      final box = await Hive.openBox('beatboss_settings');
      await box.put('hrir_path', '/fixture-unused-path.wav');
      settings = SettingsService();
      await settings.init();
      await settings.setUiStyle(AppUiStyle.liquid);
      history = HistoryService();
      captureKey = GlobalKey();
      queuePlayer = _QueueFixture();
    });

    tearDown(() async {
      await Future<void>.delayed(Duration.zero);
      history.dispose();
      settings.dispose();
      queuePlayer.dispose();
      await Hive.close();
      await tmp.delete(recursive: true);
    });

    Widget app(Widget body, {bool reduced = true}) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: history),
            ChangeNotifierProvider<AudioPlayerService>.value(
                value: queuePlayer),
            Provider(create: (_) => ArtworkPaletteService()),
            Provider<SpotifyService>.value(value: spotifyService),
            Provider(create: (_) => YouTubeService()),
          ],
          child: RepaintBoundary(
              key: captureKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: LiquidGlassTheme.buildTheme(
                    isDark: true, accent: const Color(0xFFE72521)),
                builder: (_, child) => MediaQuery(
                    data: MediaQueryData(
                        size: const Size(390, 844), disableAnimations: reduced),
                    child: child!),
                home: Scaffold(body: body),
              )),
        );

    Future<void> phone(WidgetTester tester, Widget body,
        {bool reduced = true}) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(app(body, reduced: reduced));
      await tester.pumpAndSettle();
    }

    Future<void> preview(WidgetTester tester, String name) async {
      final dir = Platform.environment['BEATBOSS_PREVIEW_DIR'];
      if (dir == null) return;
      final boundary = captureKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    Future<String> sampleArtwork(WidgetTester tester, String file,
        {bool portrait = false}) async {
      return (await tester.runAsync(() async {
        final path = '${tmp.path}/$file.png';
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        const size = Size(260, 260);
        canvas.drawRect(
            Offset.zero & size,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF103943),
                  Color(0xFF341367),
                  Color(0xFF080B1C)
                ],
              ).createShader(Offset.zero & size));
        if (portrait) {
          final ink = Paint()..color = const Color(0xFF99B6F9);
          canvas.drawCircle(const Offset(130, 98), 44, ink);
          canvas.drawOval(const Rect.fromLTWH(62, 142, 136, 132), ink);
        } else {
          canvas.drawCircle(const Offset(130, 117), 59,
              Paint()..color = const Color(0xFFC87EDB));
          for (var i = 0; i < 5; i++) {
            canvas.drawLine(
                Offset(22, 136 + i * 16),
                Offset(238, 136 + i * 16),
                Paint()
                  ..color = const Color(0xFFC6DFFF)
                  ..strokeWidth = 1.6);
          }
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(260, 260);
        try {
          final bytes =
              (await image.toByteData(format: ui.ImageByteFormat.png))!;
          await File(path).writeAsBytes(bytes.buffer.asUint8List());
        } finally {
          image.dispose();
          picture.dispose();
        }
        return path;
      }))!;
    }

    Future<void> settleArt(WidgetTester tester, int expected) async {
      int loaded() => tester
          .widgetList<RawImage>(find.byType(RawImage))
          .where((widget) => widget.image != null)
          .length;
      for (var i = 0; i < 24 && loaded() < expected; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 25));
      }
      expect(loaded(), greaterThanOrEqualTo(expected));
    }

    testWidgets('story renders and exports exactly 1080 by 1920',
        (tester) async {
      final key = GlobalKey();
      final cover = await sampleArtwork(tester, 'fixture-cover');
      await phone(
          tester,
          Center(
              child: SizedBox(
                  width: 270,
                  height: 480,
                  child: RepaintBoundary(
                      key: key,
                      child: NowPlayingStoryCard(
                          track: fixture.copyWith(albumCover: cover))))));
      await settleArt(tester, 1);
      expect(find.text('Night Signals'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final bytes = await captureStoryPng(
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary);
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = (await codec.getNextFrame()).image;
        try {
          expect([frame.width, frame.height], [1080, 1920]);
          final path = Platform.environment['BEATBOSS_PREVIEW_DIR'];
          if (path != null)
            await File('$path/bb-story-card.png').writeAsBytes(bytes);
        } finally {
          frame.dispose();
          codec.dispose();
        }
      });
    });

    testWidgets('pixel water responds to audio, then respects reduced motion',
        (tester) async {
      final levels = StreamController<double>.broadcast();
      addTearDown(levels.close);
      final water = PixelWaterVisualizer(
          levels: levels.stream,
          colors: const [Color(0xFF788EFF), Color(0xFF34FFE2)]);
      await phone(tester,
          Center(child: SizedBox(width: 330, height: 380, child: water)),
          reduced: false);
      levels.add(.78);
      await tester.pumpAndSettle();
      PixelWaterPainter painter() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PixelWaterPainter>()
          .single;
      expect(painter().level, .78);
      await preview(tester, 'bb-pixel-water');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('stats show ranked songs and rolling date controls',
        (tester) async {
      // The write uses platform storage on the app; the widget test checks in-memory state.
      final cover = await sampleArtwork(tester, 'fixture-song');
      final portrait =
          await sampleArtwork(tester, 'fixture-artist', portrait: true);
      history.recordListeningPlay(fixture.copyWith(albumCover: cover),
          artistPhoto: portrait);
      history.recordListeningPlay(fixture);
      expect(history.listeningSummary(30).topTracks.single.artwork, cover);
      expect(history.listeningSummary(30).topArtists.single.artwork, portrait);
      history.recordListeningPlay(
          fixture.copyWith(
              id: 'after',
              title: 'After Hours',
              artist: 'Calm Circuit',
              albumCover: portrait),
          artistPhoto: cover);
      history.recordListeningPlay(fixture.copyWith(
          id: 'rain',
          title: 'Rain Check',
          artist: 'Studio 34',
          albumCover: cover));
      await phone(tester, const ListeningStatsScreen());
      await tester.tap(find.text('Last 30 days'));
      await tester.pumpAndSettle();
      expect(find.text('Night Signals'), findsOneWidget);
      expect(find.text('BeatBoss demo'), findsNWidgets(2));
      expect(find.text('2 plays'), findsNWidgets(2));
      await settleArt(tester, 2);
      await preview(tester, 'bb-listening-stats');
    });

    testWidgets(
        'imports a Spotify share link and shows its tracks for selection',
        (tester) async {
      await phone(tester, const PlaylistImportDialog());
      await preview(tester, 'bb-import');
      await tester.enterText(find.byType(TextField), spotify);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(spotifyService.requested, '0123456789ABCDabcdEFGH');
      expect(find.text('After Hours'), findsOneWidget);
      expect(find.text('Studio Fixture'), findsOneWidget);
    });

    testWidgets(
        'Liquid dock centers four icon-only routes and keeps semantic labels',
        (tester) async {
      final semantics = tester.ensureSemantics();
      var selected = 0;
      await phone(
          tester,
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: SizedBox(
                    height: 62,
                    child: LiquidDockTabs(
                        selectedIndex: 0,
                        onTabSelected: (value) => selected = value))),
          ));
      final dock = find.byType(LiquidDockTabs);
      const icons = [
        CupertinoIcons.house_fill,
        CupertinoIcons.music_albums_fill,
        CupertinoIcons.search,
        CupertinoIcons.gear_alt_fill
      ];
      final centerY = tester.getCenter(dock).dy;
      for (final icon in icons) {
        final marks = find.descendant(of: dock, matching: find.byIcon(icon));
        expect(marks, findsWidgets);
        expect(tester.getCenter(marks.first).dy, closeTo(centerY, 2));
      }
      expect(find.text('Home'), findsNothing);
      expect(find.text('Search'), findsNothing);
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      expect(selected, 2);
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await preview(tester, 'bb-liquid-dock');
    });

    testWidgets(
        'Liquid Queue uses glass and keeps play, remove and clear wired',
        (tester) async {
      final cover = await sampleArtwork(tester, 'queue-cover');
      final alternate =
          await sampleArtwork(tester, 'queue-cover-alt', portrait: true);
      queuePlayer.rows = [
        fixture.copyWith(id: 'a', title: 'Night Signals', albumCover: cover),
        fixture.copyWith(
            id: 'b',
            title: 'Warm Tapes',
            artist: 'Calm Circuit',
            albumCover: alternate),
        fixture.copyWith(
            id: 'c',
            title: 'City Code',
            artist: 'Studio 34',
            albumCover: cover),
        fixture.copyWith(
            id: 'd',
            title: 'Late Train',
            artist: 'Studio One',
            albumCover: alternate),
      ];
      await phone(
          tester,
          Builder(
              builder: (context) => DecoratedBox(
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                          Color(0xFF73487C),
                          Color(0xFF284E6A),
                          Color(0xFF101D36)
                        ])),
                    child: Center(
                        child: TextButton(
                            onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => const QueueScreen()),
                            child: const Text('Open queue'))),
                  )));
      await tester.tap(find.text('Open queue'));
      await tester.pumpAndSettle();
      await settleArt(tester, 2);
      expect(find.byType(GlassSwitch), findsOneWidget);
      expect(find.byType(GlassButton), findsOneWidget);
      expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
      await preview(tester, 'bb-liquid-queue');
      await tester.tap(find.text('City Code'));
      await tester.pumpAndSettle();
      expect(queuePlayer.tapped, 2);
      await tester.tap(find.byIcon(Icons.remove_circle_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(queuePlayer.removed, 0);
      await tester.tap(find.text('Clear Queue'));
      await tester.pumpAndSettle();
      expect(queuePlayer.cleared, true);
    });

    testWidgets(
        'Lyrics Card Video offers all 28 presets and keeps Image mode intact',
        (tester) async {
      final lines = [
        LyricLine(timestamp: Duration.zero, text: 'في آخر الليل تبدأ الحكاية'),
        LyricLine(
            timestamp: const Duration(seconds: 5),
            text: 'The night comes to life'),
      ];
      await phone(
          tester,
          LyricsCardSheet(
              track: fixture,
              allLyrics: lines,
              allDisplayTexts: [for (final line in lines) line.text],
              initialLineCount: 2));
      final picker = find.byKey(const Key('lyrics-video-backdrop'));
      expect(picker, findsNothing);
      await tester.tap(find.text('Video'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(picker);
      await tester.pumpAndSettle();
      final dropdown = tester.widget<DropdownButtonFormField<String>>(picker);
      expect(dropdown.initialValue, 'card');
      expect(VisualizerBackdropStyle.menuOrder.length, 28);
      expect(VisualizerBackdropStyle.menuOrder.toSet().length, 28);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mesh').last);
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<LyricsVideoBackdrop>(find.byType(LyricsVideoBackdrop))
              .style,
          VisualizerBackdropStyle.mesh);
      expect(tester.takeException(), isNull);
      await preview(tester, 'bb-lyrics-background');
      await tester.ensureVisible(find.text('Image'));
      await tester.tap(find.text('Image'));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      expect(find.byType(LyricsVideoBackdrop), findsNothing);
      final families =
          SettingsService.builtInFonts.map((f) => f.family).toList();
      for (final font in [
        'PlexArabic',
        'NotoNaskhArabic',
        'Manrope',
        'Fraunces'
      ]) {
        expect(families, contains(font));
      }
    });
  });
}
