import 'dart:convert';
import 'dart:io';

import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/backup_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class _Addons extends Fake implements AddonService {}

class _Library extends Fake implements LocalLibraryService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final backup = BackupService.instance;
  late Directory root;
  late SettingsService settings;
  late Box box;
  late File media;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('beatboss-upgrade-');
    Hive.init(root.path);
    media = File('${root.path}/fixture.flac');
    await media.writeAsBytes([1, 2, 3]);
    box = await Hive.openBox('beatboss_settings');
    await box.putAll({
      'hrir_path': '${root.path}/local.wav',
      'ui_style': 'liquid',
      'accent_color': 0xff112233,
      'player_design': 'vinyl',
      'player_volume': 0.65,
      'addons_list': '[]',
      'downloaded_tracks': jsonEncode({'a': media.path}),
      'downloaded_tracks_meta': '{}',
      'downloaded_playlists': jsonEncode({
        'mix': {
          'name': 'آخر الليل',
          'trackIds': ['b', 'a'],
        },
      }),
    });
    settings = SettingsService();
    await settings.init();
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    await root.delete(recursive: true);
  });

  Future<BbdatBackupPreview> snapshot() async {
    final bytes = await backup.exportToBytes(
      includeLibraries: false,
      includeAddons: false,
      includeUserData: true,
    );
    final file = File('${root.path}/fixture.bbdat');
    await file.writeAsBytes(bytes, flush: true);
    return backup.parseBytes(await file.readAsBytes());
  }

  Future<void> restore(BbdatBackupPreview preview) => backup.restoreFromPreview(
        preview,
        restoreLibraries: false,
        restoreAddons: false,
        restoreUserData: true,
        settingsService: settings,
        localLibraryService: _Library(),
        addonService: _Addons(),
      );

  test('T01 legacy appearance survives two switches and two restores', () async {
    await settings.setUiStyle(AppUiStyle.aurora);
    await settings.setAccentColor(0xff445566);
    final preview = await snapshot();
    final saved = preview.sections['userData']['settings'] as Map;
    expect(saved['ui_style'], 'aurora');
    expect(saved['appearance_v1_liquid']['player_design'], 'vinyl');
    expect(saved.containsKey('downloaded_tracks'), isFalse);
    expect(saved.containsKey('addons_list'), isFalse);

    for (var pass = 0; pass < 2; pass++) {
      await settings.setAccentColor(0xff000000);
      await restore(preview);
      expect(settings.accentColorValue, 0xff445566);
      await settings.setUiStyle(AppUiStyle.liquid);
      expect(settings.accentColorValue, 0xff112233);
      expect(box.get('player_design'), 'vinyl');
      await settings.setUiStyle(AppUiStyle.aurora);
      expect(settings.accentColorValue, 0xff445566);
      expect(box.get('player_volume'), 0.65);
      expect(box.get('downloaded_tracks'), jsonEncode({'a': media.path}));
      expect(await media.readAsBytes(), [1, 2, 3]);
    }
  });

  test('T15 malformed selected settings leave all boxes intact', () async {
    final preview = await snapshot();
    final before = box.toMap();
    final meta = await Hive.openBox('local_libraries_meta');
    await meta.put('fixture', 'original');
    preview.sections['libraries'] = {
      'meta': {}, 'tracks': {}, 'favorites': {}, 'albums': {},
    };
    for (final malformed in [
      null,
      'bad',
      {'accent_color': 'not a color'},
      {'card_radius': 'sharp'},
      {'appearance_v1_aurora': []},
      {'appearance_v1_liquid': {'lyrics_font_size': 'invalid'}},
      {'appearance_v1_monolith': {'lyrics_centered': 1}},
    ]) {
      preview.sections['userData'] = {'settings': malformed};
      await expectLater(
        backup.restoreFromPreview(
          preview,
          restoreLibraries: true,
          restoreAddons: false,
          restoreUserData: true,
          settingsService: settings,
          localLibraryService: _Library(),
          addonService: _Addons(),
        ),
        throwsFormatException,
      );
      expect(meta.get('fixture'), 'original');
      expect(box.toMap(), before);
    }
  });

  test('T15 settings cannot replace local downloads or addon state', () async {
    final preview = await snapshot();
    final saved = preview.sections['userData']['settings'] as Map;
    final local = box.get('downloaded_playlists');
    expect(saved.containsKey('downloaded_playlists'), isFalse);
    expect(saved.containsKey('hrir_path'), isFalse);
    saved['downloaded_playlists'] = '{}';
    saved['addons_list'] = 'foreign';
    saved['hrir_path'] = '/another-device';
    await restore(preview);
    expect(box.get('downloaded_playlists'), local);
    expect(box.get('addons_list'), '[]');
    expect(box.get('hrir_path'), '${root.path}/local.wav');
  });

  test('T02 stable theme IDs and cover defaults survive restart', () async {
    const radii = {
      'beatboss': 12, 'aurora': 16, 'mornye': 10, 'monolith': 0,
      'liquid': 16, 'nightGlow': 22, 'outlinePop': 14,
    };
    // The seven original identities keep their order and geometry; identities
    // added later are appended after them and must not renumber these.
    expect(AppUiStyle.values.take(radii.length).map((s) => s.storageId),
        radii.keys.toList());
    expect(AppUiStyle.values.length, greaterThanOrEqualTo(radii.length));
    await box.put('appearance_v1_liquid', {'future': {'mode': 'custom'}});
    for (final style in AppUiStyle.values) {
      expect(uiStyleFromString(style.storageId), style);
      if (radii.containsKey(style.storageId)) {
        expect(style.defaultCoverRadius, radii[style.storageId]);
      }
      await settings.setUiStyle(style);
      await settings.setCardRadius(4.0 + style.index);
    }
    settings.dispose();
    await box.close();
    settings = SettingsService();
    await settings.init();
    box = Hive.box('beatboss_settings');
    for (final style in AppUiStyle.values.reversed) {
      await settings.setUiStyle(style);
      expect(box.get('ui_style'), style.storageId);
      expect(settings.cardRadius, 4.0 + style.index);
      expect(box.get('player_volume'), 0.65);
    }
    expect(box.get('appearance_v1_liquid')['future'], {'mode': 'custom'});
    expect(uiStyleFromString('unknown'), AppUiStyle.beatboss);
  });

  test('T02 lyric ranges and resets are isolated from another theme', () async {
    await settings.applyLyricsAppearance(
      style: AppUiStyle.liquid,
      size: 50,
      opacity: 0,
      centered: false,
      karaoke: false,
    );
    await settings.setUiStyle(AppUiStyle.nightGlow);
    expect(settings.lyricsFontSize, LyricsDefaults.size);
    expect(settings.lyricsDimOpacity, LyricsDefaults.dim);
    expect(settings.referenceLyricsCentered,
        LyricsDefaults.centered(AppUiStyle.nightGlow));
    expect(settings.karaokeLyrics, isTrue);
    await expectLater(
      settings.applyLyricsAppearance(
        style: AppUiStyle.liquid,
        size: 15,
        opacity: 0.35,
        centered: true,
        karaoke: true,
      ),
      throwsStateError,
    );
    expect(settings.lyricsFontSize, LyricsDefaults.size);
    await settings.setUiStyle(AppUiStyle.liquid);
    expect(settings.lyricsFontSize, 30);
    expect(settings.lyricsDimOpacity, 0.10);
    expect(settings.lyricsCentered, isFalse);
    expect(settings.karaokeLyrics, isFalse);
  });

  test('T01 stage recovery preserves legacy keys and existing overrides', () async {
    const key = 'appearance_v1_liquid';
    const stage = SettingsService.appearanceStage;
    final initial = box.get(key) as Map;
    expect(initial['accent_color'], 0xff112233);
    expect(initial['player_design'], 'vinyl');
    expect(initial.containsKey('player_volume'), isFalse);
    final downloads = box.get('downloaded_playlists');
    final paths = box.get('downloaded_tracks');

    Future<void> restart() async {
      settings.dispose();
      await box.close();
      settings = SettingsService();
      await settings.init();
      box = Hive.box('beatboss_settings');
    }

    // Interrupted before promotion. Rebuild from authoritative legacy keys.
    await box.delete(key);
    await box.put(stage, {'accent_color': 1});
    final preview = await snapshot();
    expect(preview.sections['userData']['settings'].containsKey(stage), isFalse);
    await restart();
    expect(box.get(key), initial);
    expect(box.containsKey(stage), isFalse);

    // Interrupted after promotion. Never overwrite a committed profile.
    final promoted = {...initial, 'future': 'keep'};
    await box.put(key, promoted);
    await box.put(stage, initial);
    await restart();
    await restart();
    expect(box.get(key), promoted);
    expect(box.containsKey(stage), isFalse);
    expect(box.get('accent_color'), 0xff112233);
    expect(box.get('player_design'), 'vinyl');
    expect(box.get('downloaded_tracks'), paths);
    expect(box.get('downloaded_playlists'), downloads);
    expect(await media.readAsBytes(), [1, 2, 3]);
  });

  test('T01 an unknown style is never migrated into BeatBoss', () async {
    await box.put('ui_style', 'future-glass');
    await settings.reloadFromStorage();
    expect(box.containsKey('appearance_v1_beatboss'), isFalse);
    expect(box.get('ui_style'), 'future-glass');
  });
}
