import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _LyricsSettings extends ChangeNotifier implements SettingsService {
  _LyricsSettings(this.uiStyle);

  @override
  final AppUiStyle uiStyle;
  @override
  String get lyricsScriptMode => 'original';
  @override
  double get lyricsFontSize => 20;
  @override
  double get lyricsDimOpacity => .7;
  @override
  bool get lyricsCentered => false;
  @override
  bool get referenceLyricsCentered => false;
  @override
  bool get wordSyncedLyrics => true;
  @override
  bool get karaokeLyrics => true;
  @override
  bool get lyricsDualScript => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LyricsPlayer extends ChangeNotifier implements AudioPlayerService {
  final seeks = <int>[];

  @override
  final Track currentTrack =
      Track(id: 'fixture', title: 'Night Signals', artist: 'Studio Demo');
  @override
  int get currentLyricIndex => -1;
  @override
  bool get isFetchingLyrics => false;
  @override
  bool get isPlaying => false;
  @override
  Duration get effectiveLyricPosition => const Duration(seconds: 7);
  @override
  List<LyricLine> lyrics = [
    LyricLine(timestamp: Duration.zero, text: 'Plain text'),
    LyricLine(timestamp: Duration.zero, hasTimestamp: true, text: 'Opening'),
    LyricLine(timestamp: const Duration(seconds: 12), text: 'Second verse'),
  ];

  void playbackTick() => notifyListeners();

  void replaceLyrics(List<LyricLine> lines) {
    lyrics = lines;
    notifyListeners();
  }

  @override
  Future<void> seekToLyric(int index) async {
    seeks.add(index);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final style in AppUiStyle.values) {
    testWidgets('P10 seek and card selection stay separate in ${style.name}',
        (tester) async {
      final player = _LyricsPlayer();
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AudioPlayerService>(create: (_) => player),
          ChangeNotifierProvider<SettingsService>(
            create: (_) => _LyricsSettings(style),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LyricsList(
              isDark: false,
              showHeader: false,
              showQuickTools: false,
              scrollController: scroll,
              referenceLayout: style.hasReferenceLyrics,
            ),
          ),
        ),
      ));

      // Untimed text uses the same zero value as an explicit [00:00] tag.
      await tester.tap(find.text('Plain text'));
      await tester.pumpAndSettle();
      expect(player.seeks, isEmpty);
      await tester.tap(find.text('Opening'));
      await tester.pumpAndSettle();
      expect(player.seeks, [1]);

      await tester.longPress(find.text('Plain text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second verse'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(player.seeks, [1]);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second verse'));
      await tester.pumpAndSettle();
      expect(player.seeks, [1, 2]);

      // Keep selection during ordinary player updates, but discard stale
      // indices if another provider replaces lyrics for this same track.
      await tester.longPress(find.text('Second verse'));
      await tester.pumpAndSettle();
      player.playbackTick();
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      player.replaceLyrics([
        LyricLine(timestamp: const Duration(seconds: 3), text: 'New line'),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Create Card'), findsNothing);
      await tester.tap(find.text('New line'));
      await tester.pumpAndSettle();
      expect(player.seeks, [1, 2, 0]);
    });
  }
}
