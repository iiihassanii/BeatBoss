import 'dart:io';

import 'package:beatboss/core/models/lyrics_text_style.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/settings/lyrics_appearance_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

/// P10-01: six lyric text styles, each with its own type and an Arabic
/// companion, chosen per theme and remembered.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-lyrics-style-');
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
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('every style names a typeface and an Arabic companion', () {
    for (final style in LyricsTextStyle.values) {
      expect(style.fontFamily, isNotEmpty, reason: '${style.id} family');
      expect(style.arabicFamily, isNotEmpty, reason: '${style.id} Arabic');
      expect(style.sizeOffset, greaterThan(0));
      expect(style.height, greaterThan(1.0));
    }
    final families = LyricsTextStyle.values.map((s) => s.fontFamily).toSet();
    expect(families.length, greaterThanOrEqualTo(4),
        reason: 'the six styles must not collapse into one typeface');
    expect(LyricsTextStyle.values.where((s) => s.animates).length, 1,
        reason: 'only karaoke animates');
  });

  test('an unknown or missing stored value falls back to plain', () {
    expect(LyricsTextStyle.read('nonsense'), LyricsTextStyle.plain);
    expect(LyricsTextStyle.read(null), LyricsTextStyle.plain);
    expect(LyricsTextStyle.read('mono'), LyricsTextStyle.mono);
  });

  test('each identity opens with its own style and keeps it', () async {
    await settings.setUiStyle(AppUiStyle.mornye);
    expect(settings.lyricsTextStyle, LyricsTextStyle.editorial);

    await settings.setLyricsTextStyle(LyricsTextStyle.large);
    expect(settings.lyricsTextStyle, LyricsTextStyle.large);

    // Another theme keeps its own value: the setting is per style.
    await settings.setUiStyle(AppUiStyle.cyberpunk);
    expect(settings.lyricsTextStyle, LyricsTextStyle.mono);

    await settings.setUiStyle(AppUiStyle.mornye);
    expect(settings.lyricsTextStyle, LyricsTextStyle.large,
        reason: 'a choice in one theme must survive a round trip');

    final reopened = SettingsService();
    await reopened.init();
    expect(reopened.lyricsTextStyle, LyricsTextStyle.large);
    reopened.dispose();
  });

  testWidgets('the page shows the style and stores the one chosen', (tester) async {
    final fake = _FakeSettings();
    await tester.pumpWidget(ChangeNotifierProvider<SettingsService>.value(
      value: fake,
      child: const MaterialApp(home: LyricsAppearancePage()),
    ));
    await tester.pump();

    expect(find.text('Text style'), findsOneWidget);
    expect(find.text('Plain'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lyrics-text-style')));
    await tester.pumpAndSettle();
    for (final style in LyricsTextStyle.values) {
      expect(find.byKey(ValueKey('lyrics-style-${style.id}')), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('lyrics-style-sleeve')));
    await tester.pumpAndSettle();
    expect(find.text('Sleeve'), findsOneWidget);

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(fake.savedStyle, LyricsTextStyle.sleeve);
  });
}

class _FakeSettings extends Fake with ChangeNotifier implements SettingsService {
  LyricsTextStyle style = LyricsTextStyle.plain;
  LyricsTextStyle? savedStyle;

  @override
  AppUiStyle get uiStyle => AppUiStyle.beatboss;

  @override
  double get lyricsFontSize => 16;

  @override
  double get lyricsDimOpacity => .55;

  @override
  bool get lyricsCentered => true;

  @override
  bool get referenceLyricsCentered => false;

  @override
  bool get karaokeLyrics => true;

  @override
  LyricsTextStyle get lyricsTextStyle => style;

  @override
  Future<void> applyLyricsAppearance({
    required AppUiStyle style,
    required double size,
    required double opacity,
    required bool centered,
    required bool karaoke,
    LyricsTextStyle? textStyle,
  }) async {
    savedStyle = textStyle;
    this.style = textStyle ?? this.style;
  }
}
