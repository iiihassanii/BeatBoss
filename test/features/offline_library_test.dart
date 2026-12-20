import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/downloaded_playlist.dart';
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/internet_reachability.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/downloads/downloads_screen.dart';
import 'package:beatboss/features/home/widgets/home_playlists.dart';
import 'package:beatboss/features/shared/batch_download_dialog.dart';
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

  Widget app(Widget content, {InternetReachability? network}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsService>.value(value: settings),
          ChangeNotifierProvider.value(value: local),
          ChangeNotifierProvider.value(value: downloads),
          ChangeNotifierProvider<AudioPlayerService>.value(value: player),
          if (network != null) ChangeNotifierProvider.value(value: network),
        ],
        child: RepaintBoundary(
          key: imageKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildDarkTheme(uiStyle: AppUiStyle.liquid),
            home: Scaffold(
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

  testWidgets(
      'Home replaces Playlists only while offline and restores it on reconnect',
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
    final paths = StreamController<bool>.broadcast();
    var route = true;
    var internet = true;
    final network = InternetReachability(
      pathChanges: paths.stream,
      checkPath: () async => route,
      probe: () async => internet,
      interval: const Duration(seconds: 20),
    );
    await tester.pumpWidget(app(
      const SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: HomePlaylistsSection(),
      ),
      network: network,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('You are offline'), findsNothing);
    route = false;
    internet = false;
    paths.add(false);
    await tester.pumpAndSettle();
    expect(find.text('Playlists'), findsNothing);
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text(three.title), findsNothing);
    await capture(tester, 'beatboss-offline-home');
    await tester.tap(find.text(two.title));
    expect(player.queued, ['one', 'two']);
    expect(player.start, 1);
    route = true;
    paths.add(true);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsOneWidget,
        reason: 'Wi-Fi without working internet still uses the offline shelf');
    internet = true;
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('You are offline'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    network.dispose();
    unawaited(paths.close());
  });
}
