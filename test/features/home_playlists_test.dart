import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/home/widgets/home_playlists.dart';
import 'package:beatboss/features/library/library_screen.dart';
import 'package:beatboss/features/shared/mix_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Playback extends ChangeNotifier implements AudioPlayerService {
  List<Track>? played;

  @override
  Track? get currentTrack => null;

  @override
  Future<void> playAll(List<Track> tracks, {int startIndex = 0}) async {
    played = List.of(tracks);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late LocalLibraryService local;
  late SettingsService settings;
  late _Playback player;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('beatboss-home-playlists');
    Hive.init(root.path);
    local = LocalLibraryService();
    await local.init();
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-for-this-test.wav');
    settings = SettingsService();
    await settings.init();
    player = _Playback();
  });

  tearDown(() async {
    player.dispose();
    settings.dispose();
    local.dispose();
    await Hive.close();
    await root.delete(recursive: true);
  });

  Widget app() => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: local),
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ],
        child: MaterialApp(
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: HomePlaylistsSection(),
            ),
          ),
        ),
      );

  test('looks up exact playlist IDs and reads bounded distinct artwork',
      () async {
    final one = await local.createLibrary('Night Drive');
    final zeroArt = Track(id: '0', title: 'Zero', artist: 'Demo');
    final cover1 = Track(
        id: '1',
        title: 'One',
        artist: 'Demo',
        albumCover: 'https://example.test/one.png');
    final repeated = cover1.copyWith(id: '2');
    final cover2 = Track(
        id: '3',
        title: 'Two',
        artist: 'Demo',
        albumCover: 'https://example.test/two.png');
    for (final t in [zeroArt, cover1, repeated, cover2]) {
      await local.addTrackToLibrary(one.id, t);
    }
    expect(local.getLibrary(one.id)?.trackCount, 4);
    expect(local.getLibrary('__playlist_order__'), isNull);
    expect(local.getLibraryCovers(one.id, limit: 1), [cover1.albumCover]);
    expect(
        local.getLibraryCovers(one.id), [cover1.albumCover, cover2.albumCover]);
  });

  testWidgets(
      'shows a live horizontal Made for You-style shelf and opens exact playlists',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app());
    expect(find.byType(MixCard), findsNothing);
    final empty =
        (await tester.runAsync(() => local.createLibrary('Morning Stop')))!;
    await tester.pump();
    expect(find.byType(MixCard), findsOneWidget);
    expect(find.text('Morning Stop'), findsOneWidget);
    expect(find.bySemanticsLabel('Play Morning Stop'), findsNothing);
    expect(tester.widget<ListView>(find.byType(ListView)).scrollDirection,
        Axis.horizontal);

    await tester.tap(find.text('Morning Stop'));
    await tester.pumpAndSettle();
    final detail = tester.widget<LibraryScreen>(find.byType(LibraryScreen));
    expect(detail.openLocalPlaylistId, empty.id);
    expect(find.text('Morning Stop'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(HomePlaylistsSection), findsOneWidget);

    final one = Track(id: 'p1', title: 'One', artist: 'Demo');
    final two = Track(id: 'p2', title: 'Two', artist: 'Demo');
    await tester.runAsync(() async {
      await local.updateLibrary(empty.id, 'After Hours');
      await local.addTrackToLibrary(empty.id, one);
      await local.addTrackToLibrary(empty.id, two);
    });
    await tester.pump();
    expect(find.text('Morning Stop'), findsNothing);
    final card = tester.widget<MixCard>(find.byType(MixCard));
    expect(card.title, 'After Hours');
    expect(card.subtitle, '2 songs');
    await tester.tap(find.bySemanticsLabel('Play After Hours'));
    expect(player.played?.map((track) => track.id), ['p1', 'p2']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
