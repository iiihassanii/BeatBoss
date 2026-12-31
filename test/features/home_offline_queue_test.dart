import 'package:beatboss/core/models/downloaded_playlist.dart';
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/home/widgets/home_playlists.dart';
import 'package:beatboss/features/shared/shelf_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _HomeSettings extends SettingsService {
  @override
  AppUiStyle get uiStyle => AppUiStyle.beatboss;

  @override
  double get cardRadius => 12;

  @override
  Set<String> get individualDownloadIds => {'1'};

  @override
  List<DownloadedPlaylist> getDownloadedPlaylists() => [
        const DownloadedPlaylist(
          id: 'partial',
          name: 'Road',
          trackIds: ['0', 'missing', '1'],
        ),
        const DownloadedPlaylist(id: 'empty', name: 'Sky', trackIds: ['missing']),
        for (var i = 1; i <= 16; i++)
          DownloadedPlaylist(id: 'set$i', name: 'Set $i', trackIds: const ['0']),
      ];

  @override
  List<Track> getAvailableDownloadedTracks() => [
        for (var i = 0; i < 18; i++)
          Track(id: '$i', title: 'Song $i', artist: 'Demo'),
      ];
}

class _QueueRecorder extends ChangeNotifier implements AudioPlayerService {
  List<String>? ids;
  int? index;

  @override
  Future<void> playAll(List<Track> tracks, {int startIndex = 0}) async {
    ids = tracks.map((track) => track.id).toList();
    index = startIndex;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Home offline scrolls past 16 groups and singles with correct queue',
      (tester) async {
    final player = _QueueRecorder();
    final settings = _HomeSettings();
    addTearDown(player.dispose);
    addTearDown(settings.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<AudioPlayerService>.value(value: player),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: HomeOfflineSection())),
      ),
    ));
    await tester.pumpAndSettle();

    final shelves = tester.widgetList<ShelfSection>(find.byType(ShelfSection));
    expect(shelves.map((s) => s.children.length), [17, 17]);
    expect(find.byKey(const ValueKey('offline-group-partial')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-track-0')), findsNothing);
    expect(find.byKey(const ValueKey('offline-track-1')), findsOneWidget);
    expect(player.ids, isNull);

    // Item 1 also belongs to Road. Item 0 was only requested in Road.
    await tester.tap(find.byKey(const ValueKey('offline-track-2')));
    expect(player.ids, [for (var i = 1; i < 18; i++) '$i']);
    expect(player.index, 1);
    final lastGroup = find.byKey(const ValueKey('offline-group-set16'));
    final lastSingle = find.byKey(const ValueKey('offline-track-17'));
    expect(lastGroup, findsNothing);
    expect(lastSingle, findsNothing);

    Future<void> reveal(Finder shelf, Finder card) async {
      final scrollable = find.descendant(
        of: shelf,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(card, 370, scrollable: scrollable);
      await tester.pumpAndSettle();
      expect(card.hitTestable(), findsOneWidget);
    }

    await reveal(find.byType(ShelfSection).first, lastGroup);
    await reveal(find.byType(ShelfSection).last, lastSingle);
    expect(player.index, 1);
    await tester.tap(lastSingle);
    expect(player.ids, [for (var i = 1; i < 18; i++) '$i']);
    expect(player.index, 16);
    await tester.pumpWidget(const SizedBox());
  });
}
