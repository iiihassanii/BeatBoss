import 'dart:io';
import 'package:beatboss/core/services/lyrics_script_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/core/models/lyrics_text_style.dart';
import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/lyrics/lyrics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _LyricsSettings extends ChangeNotifier implements SettingsService {
  _LyricsSettings(this.uiStyle, {this.lyricsScriptMode = 'original'});

  @override
  final AppUiStyle uiStyle;
  @override
  final String lyricsScriptMode;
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
  LyricsTextStyle get lyricsTextStyle => LyricsTextStyle.plain;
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
  testWidgets('P10 same-length provider refresh replaces transliterated lines',
      (tester) async {
    // Warm the real on-disk conversion cache outside the simulated clock.
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('lyrics-reload-');
      try {
        Hive.init(root.path);
        for (final word in ['you', 'my']) {
          await LyricsScriptService.instance.convert(
            trackId: 'fixture', rawLines: ['we', word], mode: 'devanagari');
        }
      } finally {
        await Hive.close();
        await root.delete(recursive: true);
      }
    });
    // Only built-in dictionary entries, so conversion needs no network.
    List<LyricLine> lines(String second) => [
          LyricLine(timestamp: Duration.zero, text: 'we'),
          LyricLine(timestamp: const Duration(seconds: 3), text: second),
        ];
    final player = _LyricsPlayer()..lyrics = lines('you');
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AudioPlayerService>(create: (_) => player),
        ChangeNotifierProvider<SettingsService>(
          create: (_) => _LyricsSettings(
            AppUiStyle.liquid,
            lyricsScriptMode: 'devanagari',
          ),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: LyricsList(
            isDark: false,
            showHeader: false,
            showQuickTools: false,
            scrollController: scroll,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('यू'), findsOneWidget);

    player.replaceLyrics(lines('my'));
    await tester.pump();
    expect(find.text('यू'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('माय'), findsOneWidget);
    await tester.tap(find.text('माय'));
    await tester.pumpAndSettle();
    expect(player.seeks, [1]);
  });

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

      Semantics actions(int index) => tester.widget<Semantics>(
          find.byKey(ValueKey('lyric-actions-$index')));
      expect(actions(0).properties.onTap, isNull);
      expect(actions(0).properties.onLongPress, isNotNull);
      expect(actions(1).properties.onTap, isNotNull);
      expect(actions(1).properties.label, 'Opening');

      // Untimed text uses the same zero value as an explicit [00:00] tag.
      await tester.tap(find.text('Plain text'));
      await tester.pumpAndSettle();
      expect(player.seeks, isEmpty);
      await tester.tap(find.text('Opening'));
      await tester.pumpAndSettle();
      expect(player.seeks, [1]);

      actions(0).properties.onLongPress!();
      await tester.pumpAndSettle();
      expect(actions(0).properties.selected, isTrue);
      expect(actions(1).properties.selected, isFalse);
      expect(actions(0).properties.onTap, isNotNull);
      await tester.tap(find.text('Second verse'));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      expect(player.seeks, [1]);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(actions(0).properties.onTap, isNull);
      actions(2).properties.onTap!();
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
