import 'dart:io';

import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/player/styles/design_player.dart';
import 'package:beatboss/core/models/player_design.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// P07-01: a theme's stored design is a starting value, so only an explicit
/// pick may switch that theme onto the shared design player.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late SettingsService settings;
  late Box box;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('beatboss-p07-design-');
    Hive.init(root.path);
    box = await Hive.openBox('beatboss_settings');
    settings = SettingsService();
    await settings.init();
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    await root.delete(recursive: true);
  });

  test('a seeded design is the theme default, not a choice', () async {
    await box.putAll({'ui_style': 'amoled', 'player_design': 'vinyl'});
    settings.dispose();
    settings = SettingsService();
    await settings.init();

    expect(settings.playerDesign, PlayerDesign.vinyl);
    expect(settings.playerDesignChosen, isFalse);
  });

  test('picking a design records the choice', () async {
    await settings.setPlayerDesign(PlayerDesign.reflect);
    expect(settings.playerDesign, PlayerDesign.reflect);
    expect(settings.playerDesignChosen, isTrue);
  });

  test('clearing the choice returns the theme to its own player', () async {
    await settings.setPlayerDesign(PlayerDesign.cassette);
    await settings.clearPlayerDesign();

    expect(settings.playerDesignChosen, isFalse);
    // The value stays as the theme's starting design; only the flag decides.
    expect(settings.playerDesign, PlayerDesign.cassette);
  });

  test('the shared player only stands in for a theme the user chose for',
      () async {
    // A seeded design on its own never swaps a theme's player.
    expect(designPlayerApplies(AppUiStyle.amoledBlack, false), isFalse);
    expect(designPlayerApplies(AppUiStyle.amoledBlack, true), isTrue);
    // The glass theme keeps its own implementation.
    expect(designPlayerApplies(AppUiStyle.liquid, true), isFalse);
  });

  test('a choice belongs to the theme profile it was made in', () async {
    await settings.setUiStyle(AppUiStyle.amoledBlack);
    await settings.setPlayerDesign(PlayerDesign.minimal);
    expect(settings.playerDesignChosen, isTrue);

    await settings.setUiStyle(AppUiStyle.monochrome);
    expect(settings.playerDesignChosen, isFalse);
  });
}
