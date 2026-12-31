import 'package:beatboss/core/models/offline_layout.dart';
import 'package:beatboss/features/settings/home_downloads_page.dart';
import 'package:beatboss/features/library/library_screen.dart';
import 'package:beatboss/features/settings/playlist_header_picker.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/downloaded_playlist.dart';
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/downloads/downloads_screen.dart';
import 'package:beatboss/features/home/widgets/home_playlists.dart';
import 'package:beatboss/features/shared/batch_download_dialog.dart';
import 'package:beatboss/features/shared/quick_pick_tile.dart';
import 'package:beatboss/features/shared/cover_frame.dart';
import 'package:beatboss/features/shared/media_card.dart';
import 'package:beatboss/features/shared/collection_hero.dart';
import 'package:beatboss/features/settings/player_design_settings.dart'
    show PlayerDesignDemoCover;
import 'package:beatboss/features/settings/cover_choices.dart';
import 'package:beatboss/features/settings/lyrics_appearance_page.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart' show LyricsSample;
import 'package:beatboss/features/shared/beatboss_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Player extends ChangeNotifier implements AudioPlayerService {
  List<String>? queued;
  int? start;

  @override
  Track? get currentTrack => null;

  @override
  Future<void> playAll(List<Track> tracks, {int startIndex = 0}) async {
    queued = tracks.map((track) => track.id).toList();
    start = startIndex;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings extends SettingsService {
  List<DownloadedPlaylist>? stagedGroups;

  // Dialog taps run in Flutter's simulated clock. Keep their state observable
  // here. T02 exercises the same preference through real Hive disk I/O.
  double? simulatedRadius;
  bool simulateHeader = false;
  CollectionTreatment? draftHeader;

  @override
  CollectionTreatment? get playlistHeader =>
      simulateHeader ? draftHeader : super.playlistHeader;

  @override
  Future<void> setPlaylistHeader(CollectionTreatment? choice) async {
    if (!simulateHeader) return super.setPlaylistHeader(choice);
    draftHeader = choice;
    notifyListeners();
  }

  @override
  double get cardRadius => simulatedRadius ?? super.cardRadius;

  @override
  Future<void> setCardRadius(double radius) async {
    if (simulatedRadius == null) {
      await super.setCardRadius(radius);
      return;
    }
    simulatedRadius = radius;
    notifyListeners();
  }

  @override
  Future<bool> saveDownloadedPlaylist(DownloadedPlaylist playlist) async {
    final staged = stagedGroups;
    if (staged == null) return super.saveDownloadedPlaylist(playlist);
    staged.add(playlist);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late _Settings settings;
  late LocalLibraryService local;
  late DownloadManagerService downloads;
  late _Player player;
  final imageKey = GlobalKey();
  final one = Track(id: 'one', title: 'City Lights', artist: 'Demo Artist');
  final two = Track(id: 'two', title: 'Blue Hour', artist: 'Demo Artist');
  final three = Track(id: 'three', title: 'Loose Track', artist: 'Demo Artist');
  const group = DownloadedPlaylist(
    id: 'local:collection',
    name: 'Evening Drive',
    trackIds: ['two', 'missing', 'one'],
  );

  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, name) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      if (Platform.environment.containsKey('BEATBOSS_REVIEW_FONTS')) ...[
        ('Roboto', 'InterVariable.ttf'),
        ('Inter', 'InterVariable.ttf'),
        ('Fraunces', 'Fraunces-Variable.ttf'),
        ('SpaceMono', 'SpaceMono-Regular.ttf'),
        ('LexendDeca', 'LexendDeca-Regular.ttf'),
        ('PlexArabic', 'PlexArabic-Regular.ttf'),
      ],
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
    dir = await Directory.systemTemp.createTemp('beatboss-offline-');
    Hive.init(dir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-for-test.wav');
    settings = _Settings();
    await settings.init();
    await settings.setUiStyle(AppUiStyle.liquid);
    await settings.setEnableMarquee(false);
    local = LocalLibraryService();
    await local.init();
    downloads = DownloadManagerService(settingsService: settings);
    player = _Player();
  });

  tearDown(() async {
    downloads.dispose();
    player.dispose();
    local.dispose();
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Future<void> save(Track track) async {
    final file = File('${dir.path}/${track.id}.flac')..writeAsBytesSync([1]);
    await settings.registerDownload(track.id, file.path, track: track);
  }

  // Headless Flutter uses a block font in place of system fonts.
  String? reviewFamily() {
    if (!Platform.environment.containsKey('BEATBOSS_REVIEW_FONTS')) return null;
    return switch (settings.uiStyle) {
      AppUiStyle.beatboss || AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop || AppUiStyle.mornye => 'Inter',
      _ => null,
    };
  }

  Widget app(Widget content, {bool dark = true, bool rtlLarge = false}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider.value(value: local),
          ChangeNotifierProvider.value(value: downloads),
          ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ],
        child: RepaintBoundary(
          key: imageKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              if (!rtlLarge) return child!;
              return Directionality(
                textDirection: TextDirection.rtl,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(1.4),
                  ),
                  child: child!,
                ),
              );
            },
            theme: dark
                ? AppTheme.buildDarkTheme(uiStyle: settings.uiStyle, fontFamily: reviewFamily())
                : AppTheme.buildLightTheme(uiStyle: settings.uiStyle, fontFamily: reviewFamily()),
            home: content is HomeDownloadsPage || content is MotionScope || content is LibraryScreen ? content : Scaffold(
              appBar: AppBar(
                  title:
                      Text(content is DownloadsScreen ? 'Downloads' : 'Home')),
              body: SafeArea(child: content),
            ),
          ),
        ),
      );

  Future<void> installPhoneSize(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final output = Platform.environment['BEATBOSS_TEST_PREVIEWS'];
    if (output == null) return;
    final boundary =
        imageKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final picture = await boundary.toImage(pixelRatio: 1.6);
      final data = (await picture.toByteData(format: ui.ImageByteFormat.png))!;
      picture.dispose();
      await File('$output/$name.png').writeAsBytes(data.buffer.asUint8List());
    });
  }

  test('T02 playlist header survives reload and reset only in its theme', () async {
    expect(settings.playlistHeader, isNull);
    expect(CollectionTreatment.read('future'), isNull);
    final styles = AppUiStyle.values;
    for (final option in CollectionTreatment.values) {
      await settings.setUiStyle(styles[option.index]);
      expect(settings.playlistHeader, isNull);
      await settings.setPlaylistHeader(option);
    }
    await settings.reloadFromStorage();
    for (final option in CollectionTreatment.values.toList().reversed) {
      await settings.setUiStyle(styles[option.index]);
      expect(settings.playlistHeader, option);
    }
    await settings.setPlaylistHeader(null);
    await settings.reloadFromStorage();
    expect(settings.playlistHeader, isNull);
    await settings.setUiStyle(styles[1]);
    expect(settings.playlistHeader, CollectionTreatment.monochrome);
  });

  for (final mode in ['dark', 'light', 'rtl']) {
  testWidgets('P06 collection route previews, applies and resets $mode', (t) async {
    final rtl = mode == 'rtl';
    await installPhoneSize(t);
    if (rtl) await t.binding.setSurfaceSize(const Size(320, 640));
    settings.simulateHeader = true;
    final id = (await t.runAsync(() async {
      await settings.setTheme(mode == 'light' ? 'light' : 'dark');
      await settings.setUiStyle(AppUiStyle.beatboss);
      final library = await local.createLibrary('Evening Drive');
      await local.addTrackToLibrary(library.id, one);
      await local.addTrackToLibrary(library.id, two);
      return library.id;
    }))!;
    await t.pumpWidget(app(LibraryScreen(openLocalPlaylistId: id), dark: mode != 'light', rtlLarge: rtl));
    await t.pumpAndSettle();
    Future<void> open() async {
      await t.tap(find.byTooltip(rtl ? 'ترويسة قائمة التشغيل' : 'Playlist header'));
      await t.pumpAndSettle();
      expect(find.byType(PlaylistHeaderPicker), findsOneWidget);
    }
    await open();
    if (rtl) {
      await capture(t, 'header-picker-rtl');
      expect(t.widget<Text>(find.text('تطبيق')).style?.fontFamily, 'PlexArabic');
    }
    await t.tap(find.text('Cyberpunk'));
    await t.pumpAndSettle();
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    expect(settings.playlistHeader, isNull);
    for (final option in CollectionTreatment.values) {
      await open();
      await t.ensureVisible(find.text(option.label));
      await t.pumpAndSettle();
      await t.tap(find.text(option.label));
      await t.pumpAndSettle();
      final draft = find.descendant(of: find.byType(PlaylistHeaderPicker),
          matching: find.byType(CollectionHero));
      expect(t.widget<CollectionHero>(draft).treatment, option);
      final width = t.getSize(draft).width;
      await t.ensureVisible(find.descendant(of: draft,
          matching: find.byWidgetPredicate((w) => w is FilledButton)));
      await t.pumpAndSettle();
      await capture(t, 'choice-$mode-${option.id}');
      await t.tap(find.text(rtl ? 'تطبيق' : 'Apply'));
      await t.pumpAndSettle();
      expect(settings.playlistHeader, option);
      final applied = find.byType(CollectionHero);
      expect(t.widget<CollectionHero>(applied).treatment, option);
      if (rtl) {
        expect(find.text('تشغيل'), findsOneWidget);
        expect(find.text('عدد الأغاني: 2'), findsOneWidget);
      }
      expect(t.getSize(applied).width, width);
      expect(player.queued, isNull);
      expect(find.text('Evening Drive'), findsOneWidget);
      await capture(t, 'applied-$mode-${option.id}');
    }
    final live = t.widget<CollectionHero>(find.byType(CollectionHero));
    live.onPlay();
    expect(player.queued, ['one', 'two']);
    await open();
    await t.tap(find.text(rtl ? 'استعادة الافتراضي' : 'Restore default'));
    await t.pumpAndSettle();
    expect(settings.playlistHeader, isNull);
    expect(find.byType(CollectionHero), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  }

  for (final treatment in CollectionTreatment.values) {
    testWidgets('P06 collection header ${treatment.name}', (t) async {
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      for (final mode in ['dark', 'light', 'rtl']) {
        final rtl = mode == 'rtl';
        final dark = mode != 'light';
        t.view.physicalSize = rtl ? const Size(320, 640) : const Size(390, 844);
        var plays = 0;
        var shuffles = 0;
        final play = rtl ? 'تشغيل' : 'Play';
        final shuffle = rtl ? 'تشغيل عشوائي' : 'Shuffle';
        await t.pumpWidget(MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            backgroundColor: dark ? Colors.black : Colors.white,
            body: SingleChildScrollView(
              child: RepaintBoundary(
                key: imageKey,
                child: Builder(builder: (context) => Directionality(
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      highContrast: rtl,
                      textScaler: TextScaler.linear(rtl ? 1.4 : 1),
                    ),
                    child: CollectionHero(
                      treatment: treatment,
                      title: rtl ? 'بعد منتصف الليل' : 'After Midnight',
                      category: rtl ? 'قائمة تشغيل' : 'PLAYLIST',
                      byline: rtl ? '١٢ أغنية · ٤٣ دقيقة' : '12 tracks · 43 min',
                      artwork: const CustomPaint(painter: PlayerDesignDemoCover()),
                      playLabel: play,
                      shuffleLabel: shuffle,
                      onPlay: () => plays++,
                      onShuffle: () => shuffles++,
                    ),
                  ),
                )),
              ),
            ),
          ),
        ));
        await t.pumpAndSettle();
        await capture(t, 'collection-${treatment.name}-$mode');
        final title = find.text(rtl ? 'بعد منتصف الليل' : 'After Midnight');
        final art = find.byWidgetPredicate((w) =>
            w is CustomPaint && w.painter is PlayerDesignDemoCover);
        expect(t.getTopLeft(title).dy < t.getTopLeft(art).dy,
            treatment == CollectionTreatment.monochrome ||
                treatment == CollectionTreatment.softTouch ||
                (rtl && treatment == CollectionTreatment.retroAnalog));
        final playButton = find.byWidgetPredicate((w) => w is FilledButton);
        expect(t.getSize(playButton).height, greaterThanOrEqualTo(48));
        final style = t.widget<FilledButton>(playButton).style!;
        final bg = style.backgroundColor!.resolve({})!.computeLuminance();
        final fg = style.foregroundColor!.resolve({})!.computeLuminance();
        expect((bg > fg ? bg + .05 : fg + .05) / (bg > fg ? fg + .05 : bg + .05),
            greaterThanOrEqualTo(4.5));
        await t.ensureVisible(find.text(play));
        await t.pumpAndSettle();
        await t.tap(find.text(play));
        await t.tap(find.byTooltip(shuffle));
        await t.pumpAndSettle();
        expect([plays, shuffles], [1, 1]);
        expect(player.queued, isNull);
        expect(t.takeException(), isNull);
      }
    });
  }

  test('T09 restart between collection and single removal keeps shared file', () async {
    await save(one);
    final path = settings.getDownloadedTracks()[one.id]!;
    await settings.registerDownload(two.id, path, track: two);
    await settings.markIndividualDownload(two.id);
    const album = DownloadedPlaylist(
      id: 'album:restart',
      name: 'Restart',
      trackIds: ['one'],
    );
    await settings.saveDownloadedPlaylist(album);
    await settings.reloadFromStorage();
    expect(await downloads.removeOfflineEntry(one.id, collectionId: album.id), isTrue);
    for (var pass = 0; pass < 2; pass++) {
      await settings.reloadFromStorage();
      expect(settings.getDownloadedTracks(), {two.id: path});
      expect(settings.getDownloadedTracksMeta().keys, [two.id]);
      expect(settings.individualDownloadIds, {two.id});
      expect(await File(path).exists(), isTrue);
    }
    expect(await downloads.removeOfflineEntry(two.id), isTrue);
    await settings.reloadFromStorage();
    expect(await File(path).exists(), isFalse);
    expect(settings.getDownloadedTracks(), isEmpty);
  });

  test('T09 two track IDs sharing a file count once and release it last', () async {
    await save(one);
    final path = settings.getDownloadedTracks()[one.id]!;
    final file = File(path);
    await settings.registerDownload(two.id, path, track: two);
    for (final track in [one, two]) {
      await settings.markIndividualDownload(track.id);
    }
    expect(await settings.getStorageSize(), await file.length());
    expect(await downloads.removeOfflineEntry(one.id), isTrue);
    expect(await file.exists(), isTrue);
    expect(settings.individualDownloadIds, {two.id});
    expect(settings.getDownloadedTracksMeta().keys, [two.id]);
    expect(await downloads.removeOfflineEntry(two.id), isTrue);
    expect(await file.exists(), isFalse);
    expect(await settings.getStorageSize(), 0);
  });

  test('T09 clear downloaded media removes stale metadata and ownership', () async {
    await save(one);
    await settings.markIndividualDownload(one.id);
    await settings.saveDownloadedPlaylist(group);
    await settings.clearCache();
    await settings.reloadFromStorage();
    expect(settings.getDownloadedTracks(), isEmpty);
    expect(settings.getDownloadedTracksMeta(), isEmpty);
    expect(settings.getDownloadedPlaylists(), isEmpty);
    expect(settings.individualDownloadIds, isEmpty);
  });

  test('T09 redownloading a removed track does not rejoin its collection', () async {
    await save(one);
    await save(two);
    await settings.saveDownloadedPlaylist(group);
    expect(await downloads.removeOfflineEntry(one.id, collectionId: group.id), isTrue);
    await save(one);
    await settings.markIndividualDownload(one.id);
    await settings.reloadFromStorage();
    final retained = settings.getDownloadedPlaylists().single;
    expect(retained.trackIds, ['two', 'missing']);
    final shelf = OfflineShelf(settings.getAvailableDownloadedTracks(), [retained],
        individual: settings.individualDownloadIds);
    expect(shelf.orderedTracks(retained).single.id, two.id);
    expect(shelf.singles.single.id, one.id);
  });

  test('T09 single and two collections retain one copy until last removal', () async {
    await save(one);
    await save(two);
    final file = File(settings.getDownloadedTracks()[one.id]!);
    await settings.markIndividualDownload(one.id);
    await settings.markIndividualDownload(one.id);
    await settings.saveDownloadedPlaylist(group);
    const other = DownloadedPlaylist(
      id: 'album:other',
      name: 'آخر الليل',
      trackIds: ['one'],
    );
    await settings.saveDownloadedPlaylist(other);
    await settings.saveDownloadedPlaylist(other);
    await settings.reloadFromStorage();

    OfflineShelf shelf() => OfflineShelf(settings.getAvailableDownloadedTracks(),
        settings.getDownloadedPlaylists(), individual: settings.individualDownloadIds);
    expect(shelf().groups.length, 2);
    expect(shelf().singles.single.id, one.id);
    expect(settings.individualDownloadIds, {one.id});
    expect(await downloads.removeOfflineEntry(one.id, collectionId: group.id), isTrue);
    expect(shelf().orderedTracks(shelf().groups.first).single.id, two.id);
    expect(shelf().singles.single.id, one.id);
    expect(await downloads.removeOfflineEntry(one.id), isTrue);
    expect(file.existsSync(), isTrue);
    expect(shelf().singles, isEmpty);
    expect(shelf().orderedTracks(other).single.id, one.id);
    expect(await downloads.removeOfflineEntry(one.id, collectionId: other.id), isTrue);
    expect(settings.getDownloadedTracks().containsKey(one.id), isFalse);
    expect(file.existsSync(), isFalse);
    expect(settings.isDownloaded(two.id), isTrue);
  });

  testWidgets('groups offline tracks by playlist order without duplicate rows',
      (tester) async {
    await installPhoneSize(tester);
    await tester.runAsync(() async {
      await save(one);
      await save(two);
      await save(three);
      expect(await settings.saveDownloadedPlaylist(group), isTrue);
      await settings.reloadFromStorage();
      expect(settings.getDownloadedPlaylists().single.trackIds, group.trackIds);
    });
    await tester.pumpWidget(app(const DownloadsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Evening Drive'), findsOneWidget);
    expect(find.text(three.title), findsOneWidget);
    expect(find.text(one.title), findsNothing);
    await capture(tester, 'beatboss-grouped-downloads');
    await tester.tap(find.text('Evening Drive'));
    await tester.pumpAndSettle();
    final oneY = tester.getTopLeft(find.text(one.title)).dy;
    final twoY = tester.getTopLeft(find.text(two.title)).dy;
    expect(twoY, lessThan(oneY));
    expect(find.text(three.title), findsNothing);
    await capture(tester, 'beatboss-downloaded-playlist');
    await tester.tap(find.text(one.title));
    expect(player.queued, ['two', 'one']);
    expect(player.start, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Download All groups an already downloaded playlist without a transfer',
      (tester) async {
    await tester.runAsync(() async {
      await save(one);
      await save(two);
    });
    settings.stagedGroups = [];
    final downloadPlaylist = DownloadedPlaylist(
        id: group.id, name: group.name, trackIds: [two.id, one.id]);
    await tester.pumpWidget(app(const SizedBox()));
    unawaited(showDialog<void>(
      context: tester.element(find.byType(Scaffold)),
      builder: (_) =>
          BatchDownloadDialog(tracks: [two, one], playlist: downloadPlaylist),
    ));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Playlist saved in Downloads'), findsOneWidget);
    expect(settings.stagedGroups!.single.trackIds, [two.id, one.id]);
    expect(downloads.hasActiveDownloads, isFalse);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  for (final style in AppUiStyle.values) {
    testWidgets('P04 lyric sample in ${style.storageId}', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.runAsync(() => settings.setUiStyle(style));
      for (final mode in ['dark', 'light', 'rtl']) {
        final rtl = mode == 'rtl';
        final dark = mode != 'light';
        tester.view.physicalSize =
            rtl ? const Size(320, 640) : const Size(390, 780);
        await tester.runAsync(() async {
          await settings.setTheme(dark ? 'dark' : 'light');
          await settings.setKaraokeLyrics(false);
        });
        await tester.pumpWidget(app(
          MotionScope(
            style: style,
            child: Builder(builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                highContrast: rtl,
                disableAnimations: rtl,
              ),
              child: LyricsAppearancePage(key: ValueKey(mode)),
            )),
          ),
          dark: dark,
          rtlLarge: rtl,
        ));
        await tester.pumpAndSettle();
        final rows = find.descendant(
          of: find.byType(LyricsSample),
          matching: find.byType(AnimatedDefaultTextStyle),
        );
        final inactive = tester.widget<AnimatedDefaultTextStyle>(rows.last);
        expect(inactive.duration, rtl
            ? Duration.zero
            : BeatBossMotion.lyricLine * MotionScope.tempo(style));
        if (rtl) {
          expect(inactive.style.color!.a, greaterThanOrEqualTo(.81));
          expect(find.byKey(const ValueKey('lyrics-high-contrast'),
              skipOffstage: false), findsOneWidget);
          expect(find.textContaining('82%', skipOffstage: false), findsOneWidget);
          expect(find.descendant(
            of: find.byType(LyricsSample),
            matching: find.byType(ImageFiltered),
          ), findsNothing);
        }
        await capture(tester, 'lyrics-${style.storageId}-$mode');
        final second = find.text(rtl ? 'والليل يغنّي معانا' : 'Take me home');
        await tester.ensureVisible(second);
        await tester.pumpAndSettle();
        await tester.tap(second);
        await tester.pumpAndSettle();
        final active = tester.widget<AnimatedDefaultTextStyle>(rows.last);
        expect(active.style.color!.a, 1.0);
        expect(settings.karaokeLyrics, isFalse);
        expect(settings.lyricsDimOpacity, LyricsDefaults.dim);
        expect(player.queued, isNull);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('P04 cover draft and saved card in ${style.storageId}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.runAsync(() => settings.setUiStyle(style));

      Future<void> press(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      double radius(String key) {
        final frame = tester.widget<CoverFrame>(find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(CoverFrame),
        ));
        expect(frame.style, style);
        return CoverFrame.radius(frame.style, frame.preference);
      }

      for (final mode in ['dark', 'light', 'rtl']) {
        final rtl = mode == 'rtl';
        final dark = mode != 'light';
        tester.view.physicalSize = rtl ? const Size(320, 640) : const Size(390, 780);
        await tester.runAsync(() async {
          await settings.setTheme(dark ? 'dark' : 'light');
          settings.simulatedRadius = 4;
        });
        await tester.pumpWidget(app(
          Builder(builder: (context) => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const MediaCard(
                key: ValueKey('live-cover'),
                title: 'After midnight',
                subtitle: 'BeatBoss',
              ),
              TextButton(
                key: const ValueKey('open-cover'),
                onPressed: () => CoverChoices.edit(context, settings),
                child: const Text('Edit'),
              ),
            ]),
          )),
          dark: dark,
          rtlLarge: rtl,
        ));
        await tester.pumpAndSettle();
        await press('open-cover');
        await press('cover-reset');
        expect(radius('cover-draft'), style.defaultCoverRadius);
        if (rtl) expect(find.text('آخر الليل'), findsOneWidget);
        expect(settings.cardRadius, 4);
        await capture(tester, 'cover-${style.storageId}-$mode');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(radius('live-cover'), 4);
        await press('open-cover');
        await press('cover-choice-20.0');
        final draft = radius('cover-draft');
        expect(draft, 20);
        expect(settings.cardRadius, 4);
        await press('cover-apply');
        expect(radius('live-cover'), draft);
        expect(player.queued, isNull);
        expect(tester.takeException(), isNull);
      }
    });

    for (final rtlLarge in [false, true]) {
      final variant = rtlLarge ? 'rtl-large' : 'offline';
      testWidgets('Home offline and quick picks render in ${style.name} $variant',
          (tester) async {
        final size = Size(rtlLarge ? 320 : 390, 780);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.runAsync(() async {
          await settings.setUiStyle(style);
          await save(one);
          await save(three);
          await settings.saveDownloadedPlaylist(group);
        });
        for (final dark in [true, false]) {
          final mode = dark ? 'dark' : 'light';
          await tester.runAsync(() => settings.setTheme(mode));
          await tester.pumpWidget(app(
            const SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                QuickPickGrid(tiles: [
                  QuickPickTile(title: 'First light', playing: true),
                  QuickPickTile(title: 'آخر الليل'),
                ]),
                HomeOfflineSection(),
              ]),
            ),
            dark: dark,
            rtlLarge: rtlLarge,
          ));
          await tester.pumpAndSettle();
          await capture(tester, '$variant-${style.name}-$mode');
          expect(find.text(group.name), findsOneWidget);
          expect(find.text('1 song'), findsOneWidget);
          expect(find.text(three.title), findsOneWidget);
          expect(find.text(one.title), findsNothing);
          expect(find.text('آخر الليل'), findsOneWidget);
          expect(tester.getSize(find.byType(Scaffold)), size);
          if (rtlLarge) {
            final context = tester.element(find.byType(HomeOfflineSection));
            expect(MediaQuery.sizeOf(context), size);
            final scroll = Scrollable.of(context).position;
            scroll.jumpTo(scroll.maxScrollExtent);
            await tester.pumpAndSettle();
            await capture(tester, 'tracks-${style.name}-$mode');
            expect(tester.getBottomLeft(find.text(three.title)).dy,
                lessThanOrEqualTo(size.height));
            expect(tester.getBottomLeft(find.text('Downloaded Tracks')).dy,
                lessThanOrEqualTo(tester.getTopLeft(find.text('See all').last).dy));
            scroll.jumpTo(0);
            await tester.pumpAndSettle();
            expect(Directionality.of(context), TextDirection.rtl);
            expect(MediaQuery.textScalerOf(context).scale(10), closeTo(14, 0.01));
          }
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  test('Home offline layout survives switching and reload without cross-theme changes', () async {
    expect(OfflineLayout.read('unknown'), OfflineLayout.groupsFirst);
    for (final value in OfflineLayout.values) {
      await settings.setOfflineLayout(value);
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.offlineLayout, OfflineLayout.groupsFirst);
      await settings.setUiStyle(AppUiStyle.liquid);
      await settings.reloadFromStorage();
      expect(settings.offlineLayout, value);
    }
  });

  for (final dark in [true, false]) {
    testWidgets('Home offline layout preview and applied shelves $dark', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final mode = dark ? 'dark' : 'light';
      await tester.runAsync(() async {
        await settings.setUiStyle(AppUiStyle.beatboss);
        await settings.setTheme(mode);
        await save(one);
        await save(three);
        await settings.saveDownloadedPlaylist(group);
      });
      for (final option in OfflineLayout.values) {
        await tester.runAsync(() => settings.setOfflineLayout(OfflineLayout.groupsFirst, small: false));
        await tester.pumpWidget(app(const HomeDownloadsPage(), dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('layout-${option.id}')));
        await tester.pumpAndSettle();
        expect(settings.offlineLayout, OfflineLayout.groupsFirst);
        final small = option == OfflineLayout.songsFirst;
        if (small) {
          await tester.tap(find.text('Compact cards'));
          await tester.pumpAndSettle();
          expect(settings.smallOfflineCards, isFalse);
          expect(tester.getSize(find.byType(MediaCard).first).width, 112);
        }
        await capture(tester, 'layout-$mode-${option.id}-preview');
        if (option != OfflineLayout.groupsFirst) {
          await tester.runAsync(() async {
            final done = Completer<void>();
            void changed() {
              if (!done.isCompleted && settings.offlineLayout == option) done.complete();
            }
            settings.addListener(changed);
            try {
              await tester.tap(find.text('Apply'));
              await done.future.timeout(const Duration(seconds: 4));
            } finally {
              settings.removeListener(changed);
            }
          });
          await tester.pumpAndSettle();
        }
        expect(settings.offlineLayout, option);
        expect(settings.smallOfflineCards, small);
        await tester.pumpWidget(app(const SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: HomeOfflineSection()), dark: dark));
        await tester.pumpAndSettle();
        if (small) expect(tester.getSize(find.byType(MediaCard).first).width, 112);
        final groups = find.text(group.name);
        final tracks = find.text(three.title);
        final both = option == OfflineLayout.groupsFirst || option == OfflineLayout.songsFirst;
        expect(groups, both || option == OfflineLayout.groupsOnly ? findsOneWidget : findsNothing);
        expect(tracks, both || option == OfflineLayout.songsOnly ? findsOneWidget : findsNothing);
        if (both) {
          expect(tester.getTopLeft(groups).dy < tester.getTopLeft(tracks).dy,
              option == OfflineLayout.groupsFirst);
        }
        expect(settings.getAvailableDownloadedTracks(), hasLength(2));
        await capture(tester, 'layout-$mode-${option.id}-live');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('Home offline separates saved groups from single tracks',
      (tester) async {
    await installPhoneSize(tester);
    await tester.runAsync(() async {
      await save(one);
      await save(two);
      await save(three);
      expect(await settings.saveDownloadedPlaylist(group), isTrue);
    });
    await tester.pumpWidget(app(const SingleChildScrollView(
      child: HomeOfflineSection(),
    )));
    await tester.pumpAndSettle();
    expect(find.text(group.name), findsOneWidget);
    expect(find.text(one.title), findsNothing);
    expect(find.text(two.title), findsNothing);
    await tester.tap(find.text(three.title));
    expect(player.queued, ['three']);
    await tester.tap(find.text(group.name));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(two.title)).dy,
        lessThan(tester.getTopLeft(find.text(one.title)).dy));
  });

  testWidgets('Home offline stays below Playlists and shows only saved songs',
      (tester) async {
    await installPhoneSize(tester);
    await tester.runAsync(() async {
      await local.createLibrary('Regular Playlist');
      await save(one);
      await save(two);
      final missing = three.copyWith(id: 'gone');
      await settings.registerDownload(missing.id, '${dir.path}/missing.flac',
          track: missing);
    });
    await tester.pumpWidget(app(const SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [HomePlaylistsSection(), HomeOfflineSection()]),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('offline'), findsOneWidget);
    expect(find.text('You are offline'), findsNothing);
    expect(find.text(three.title), findsNothing);
    expect(tester.getTopLeft(find.text('offline')).dy,
        greaterThan(tester.getTopLeft(find.text('Playlists')).dy));
    await capture(tester, 'beatboss-offline-home');
    await tester.tap(find.text(two.title));
    expect(player.queued, ['one', 'two']);
    expect(player.start, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Home still shows the offline heading when no songs are saved',
      (tester) async {
    await tester.pumpWidget(app(const HomeOfflineSection()));
    expect(find.text('offline'), findsOneWidget);
    expect(find.text('No downloaded songs yet'), findsOneWidget);
  });
}
