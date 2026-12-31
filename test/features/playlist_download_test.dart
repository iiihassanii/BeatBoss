import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/models/addon_models.dart';
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/downloads/downloads_screen.dart';
import 'package:beatboss/features/shared/track_list_tile.dart';
import 'package:beatboss/features/shared/batch_download_dialog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:beatboss/core/services/transfer_scheduler.dart';

// 64 ms of generated mono silence, FLAC.
final _flacSample = base64Decode(
  'ZkxhQwAAACICQAJAAAALAAALAfQA8AAAAgAPNDsJMRJqIPEz1nwrAYo7hAAALg0AAABM'
  'YXZmNjIuMTIuMTAzAQAAABUAAABlbmNvZGVyPUxhdmY2Mi4xMi4xMDP/+JQIACAAAAD9Ww==',
);

List<int> _mp4Box(String type, List<int> bytes) => [
      ...Uint8List.view((ByteData(4)..setUint32(0, bytes.length + 8)).buffer),
      ...ascii.encode(type),
      ...bytes,
    ];

class _LoopbackHttpOverrides extends HttpOverrides {}

class _Player extends ChangeNotifier implements AudioPlayerService {
  @override
  Track? get currentTrack => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Addons extends AddonService {
  _Addons(SettingsService settings) : super(settingsService: settings);

  @override
  Future<AddonStreamResult?> getStreamResult(
    String trackId, {
    String? addonId,
    String? isrc,
    String? title,
    String? artist,
  }) async =>
      AddonStreamResult(
        url: 'https://example.test/$trackId.flac',
        headers: const {'User-Agent': 'FixtureClient/1.0'},
      );
}

class _Downloads extends DownloadManagerService {
  _Downloads(SettingsService settings) : super(settingsService: settings);

  late final Completer<bool> response;
  Track? requestedTrack;
  Map<String, String>? requestedHeaders;
  int? failureStatus;
  DownloadFailureStage? failureStage;

  @override
  DownloadFailureStage? getFailureStage(String id) => failureStage;

  @override
  int? getHttpFailureStatus(String id) => failureStatus;

  @override
  bool isDownloading(String id) =>
      requestedTrack?.id == id && !response.isCompleted;

  @override
  double? getProgress(String id) => isDownloading(id) ? 50 : null;

  @override
  Future<bool> downloadTrack({
    bool individual = true,
    required Track track,
    required String streamUrl,
    Map<String, String>? streamHeaders,
    void Function(double)? onProgress,
    void Function(bool, String?)? onComplete,
    TransferPriority priority = TransferPriority.foreground,
  }) async {
    response = Completer<bool>();
    requestedTrack = track;
    requestedHeaders = streamHeaders;
    notifyListeners();
    final ok = await response.future;
    notifyListeners();
    onComplete?.call(ok, ok ? null : 'Synthetic failure');
    return ok;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  late LocalLibraryService local;
  late AddonService addons;
  late _Player player;
  late _Downloads downloads;
  final track = Track(
    id: 'demo-1',
    title: 'Demo Song',
    artist: 'Demo Artist',
    streamURL: 'https://example.test/song.m4a',
  );
  final imageKey = GlobalKey();

  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, name) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ('packages/cupertino_icons/CupertinoIcons', 'CupertinoIcons.ttf'),
    ]) {
      final bytes = await File('$fonts/$name').readAsBytes();
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-download-');
    Hive.init(dir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-for-this-test.wav');
    settings = SettingsService();
    await settings.init();
    await settings.setUiStyle(AppUiStyle.liquid);
    await settings.setEnableMarquee(false);
    local = LocalLibraryService();
    await local.init();
    addons = _Addons(settings);
    player = _Player();
    downloads = _Downloads(settings);
  });

  tearDown(() async {
    downloads.dispose();
    player.dispose();
    addons.dispose();
    local.dispose();
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Widget app(Widget content) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: local),
          ChangeNotifierProvider<AudioPlayerService>.value(value: player),
          ChangeNotifierProvider<DownloadManagerService>.value(
              value: downloads),
          ChangeNotifierProvider.value(value: addons),
        ],
        child: RepaintBoundary(
          key: imageKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildDarkTheme(uiStyle: AppUiStyle.liquid),
            home: Scaffold(body: SafeArea(child: content)),
          ),
        ),
      );

  Widget playlist() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Demo Playlist', style: TextStyle(fontSize: 28)),
          ),
          TrackListTile(
              track: track, tracks: [track], index: 0, liquidPlaylistRow: true),
        ],
      );

  Future<void> storeFile() async {
    final file = File('${dir.path}/Demo Song.m4a')..writeAsBytesSync([1, 2]);
    await settings.registerDownload(track.id, file.path, track: track);
  }

  Future<void> beginInOverflow(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(playlist()));
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(downloads.requestedTrack?.id, track.id);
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

  testWidgets(
      'Liquid playlist keeps download in overflow and shows its saved status',
      (tester) async {
    await beginInOverflow(tester);
    await tester.runAsync(storeFile);
    downloads.response.complete(true);
    await tester.pumpAndSettle();
    final saved = find.byTooltip('Downloaded');
    expect(saved, findsOneWidget);
    expect(find.text('Downloaded'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await capture(tester, 'beatboss-playlist-downloaded');
    await tester.pumpWidget(app(const DownloadsScreen()));
    await tester.pump();
    expect(find.text('Demo Song'), findsOneWidget);
    expect(find.text('No downloaded songs yet'), findsNothing);
    await capture(tester, 'beatboss-downloads-list');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed download does not report success or list the track',
      (tester) async {
    await beginInOverflow(tester);
    downloads.failureStage = DownloadFailureStage.storage;
    downloads.response.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Could not write to the download folder'), findsOneWidget);
    expect(settings.getDownloadedTracksList(), isEmpty);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Download All counts a failed transfer as failed and keeps the result',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(const SizedBox()));
    final context = tester.element(find.byType(Scaffold));
    unawaited(showDialog<void>(
      context: context,
      builder: (_) => BatchDownloadDialog(tracks: [track]),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download 1 Songs'));
    await tester.pump();
    expect(downloads.requestedTrack?.id, track.id);
    expect(
        downloads.requestedHeaders, const {'User-Agent': 'FixtureClient/1.0'});
    downloads.failureStatus = 403;
    downloads.failureStage = DownloadFailureStage.transfer;
    downloads.response.complete(false);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Finished! 0 successful, 1 failed.'), findsOneWidget);
    expect(find.text('0 / 1 completed'), findsOneWidget);
    expect(find.text('HTTP 403'), findsOneWidget);
    expect(find.text('Could not receive the audio file'), findsOneWidget);
    expect(settings.getDownloadedTracksList(), isEmpty);
    await capture(tester, 'beatboss-batch-result');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(BatchDownloadDialog), findsNothing);
  });

  test(
      'native media transfer preserves the declared client and lists a saved file',
      () => HttpOverrides.runWithHttpOverrides(() async {
            final sample = _flacSample;
            final server =
                await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
            addTearDown(() => server.close(force: true));
            String? observedAgent;
            String? observedCookie;
            server.listen((request) async {
              observedAgent =
                  request.headers.value(HttpHeaders.userAgentHeader);
              observedCookie = request.headers.value(HttpHeaders.cookieHeader);
              if (request.uri.path == '/missing') {
                request.response.statusCode = HttpStatus.notFound;
              } else {
                request.response.headers.contentType =
                    ContentType('audio', 'flac');
                request.response.contentLength = sample.length;
                request.response.add(sample);
              }
              await request.response.close();
            });
            final service = DownloadManagerService(settingsService: settings);
            addTearDown(service.dispose);
            await settings.setDownloadLocation('${dir.path}/BeatBoss');
            final base = 'http://127.0.0.1:${server.port}';
            expect(
                await service.downloadTrack(
                  track: track,
                  streamUrl: '$base/song',
                  streamHeaders: const {
                    'user-agent': 'FixtureClient/1.0',
                    'Cookie': 'ignored'
                  },
                ),
                isTrue);
            expect(settings.individualDownloadIds, {track.id});
            expect(observedAgent, 'FixtureClient/1.0');
            expect(observedCookie, isNull);
            final path = settings.getLocalPath(track.id)!;
            expect(await File(path).exists(), isTrue);
            expect(await File(path).length(), greaterThan(0));
            await settings.reloadFromStorage();
            expect(settings.getDownloadedTracksList().single.id, track.id);
            expect(
                await service.downloadTrack(
                  track: track.copyWith(id: 'failed', title: 'Not Found'),
                  streamUrl: '$base/missing',
                ),
                isFalse);
            expect(service.getHttpFailureStatus('failed'), HttpStatus.notFound);
            expect(settings.individualDownloadIds, {track.id});
            expect(settings.getDownloadedTracksList().map((entry) => entry.id),
                [track.id]);
          }, _LoopbackHttpOverrides()));

  test(
      'an unusable saved folder is repaired instead of failing every download',
      () async {
    final service = DownloadManagerService(settingsService: settings);
    addTearDown(service.dispose);
    final notDirectory = File('${dir.path}/not-a-folder')
      ..writeAsStringSync('fixture');
    await settings.setDownloadLocation(notDirectory.path);

    // The saved path cannot be written, so the app moves to its own folder
    // rather than reporting a storage failure for every track.
    final repaired = await settings.resolveWritableDownloadLocation();
    expect(repaired, isNot(notDirectory.path));
    expect(Directory(repaired).existsSync() || repaired.isNotEmpty, isTrue);
    expect(await settings.getDownloadLocation(), repaired);

    expect(
        await service.downloadTrack(
            track: track, streamUrl: 'https://example.test/audio'),
        isFalse);
    expect(service.getFailureStage(track.id), isNot(DownloadFailureStage.storage),
        reason: 'the folder problem was repaired, so this is a transfer result');
    expect(await service.downloadTrack(track: track, streamUrl: ''), isFalse);
    expect(service.getFailureStage(track.id), DownloadFailureStage.source);
    expect(settings.getDownloadedTracksList(), isEmpty);
  });

  test(
      'downloads unencrypted segmented audio to a new folder',
      () => HttpOverrides.runWithHttpOverrides(() async {
            final server =
                await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
            addTearDown(() => server.close(force: true));
            final base = 'http://127.0.0.1:${server.port}';
            final manifest = '''<MPD mediaPresentationDuration="PT0.064S">
<Representation id="sample" bandwidth="1000">
<SegmentTemplate initialization="$base/init" media="$base/part-\$Number\$">
<SegmentTimeline><S d="1" /></SegmentTimeline>
</SegmentTemplate></Representation></MPD>''';
            final uri = Uri.dataFromString(manifest,
                mimeType: 'application/dash+xml', encoding: utf8, base64: true);
            server.listen((request) async {
              final bytes = request.uri.path == '/init'
                  ? _mp4Box(
                      'dfLa', [0, 0, 0, 0, 0x80, ..._flacSample.sublist(5, 42)])
                  : _mp4Box(
                      'mdat', _flacSample.sublist(_flacSample.length - 11));
              request.response.contentLength = bytes.length;
              request.response.add(bytes);
              await request.response.close();
            });
            final destination = Directory('${dir.path}/new-offline-directory');
            await settings.setDownloadLocation(destination.path);
            expect(await destination.exists(), isFalse);
            final service = DownloadManagerService(settingsService: settings);
            addTearDown(service.dispose);
            expect(
                await service.downloadTrack(
                    track: track, streamUrl: uri.toString()),
                isTrue);
            expect(settings.getDownloadedTracksList().single.id, track.id);
            final saved =
                await File(settings.getLocalPath(track.id)!).readAsBytes();
            expect(saved.take(4).toList(), ascii.encode('fLaC'));
            expect(saved.length, greaterThan(42));
          }, _LoopbackHttpOverrides()));
}
