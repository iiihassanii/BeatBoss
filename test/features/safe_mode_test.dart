import 'dart:io';

import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Safe mode is the way out when an add-on misbehaves: one switch, no server
/// contacted, the local library still works. These tests hold the two promises
/// that matter - the choice survives a restart, and the add-on router stops
/// asking - plus the rule that an error we log never carries the query string
/// an add-on's settings travelled in.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-safe-mode-');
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

  test('safe mode is off until the owner turns it on, and survives a restart',
      () async {
    expect(settings.safeMode, isFalse);

    await settings.setSafeMode(true);
    expect(settings.safeMode, isTrue);

    final reopened = SettingsService();
    await reopened.init();
    expect(reopened.safeMode, isTrue,
        reason: 'a recovery switch that forgets itself is not a way out');
    reopened.dispose();
  });

  test('the add-on router reads safe mode from the settings', () async {
    final addons = AddonService(settingsService: settings);
    expect(addons.safeMode, isFalse);

    await settings.setSafeMode(true);
    expect(addons.safeMode, isTrue);
    addons.dispose();
  });

  test('a logged add-on error keeps the host and path, not the query', () {
    final addons = AddonService(settingsService: settings);
    final error = DioException(
      requestOptions: RequestOptions(
        method: 'GET',
        path: 'https://addon.example/search?q=hello&token=super-secret',
      ),
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: RequestOptions(path: '/search'),
          statusCode: 503),
    );

    final text = addons.redactedError(error);
    expect(text, contains('addon.example'));
    expect(text, contains('/search'));
    expect(text, contains('503'));
    expect(text, isNot(contains('super-secret')));
    expect(text, isNot(contains('token')));
    expect(text, isNot(contains('hello')));
    addons.dispose();
  });

  test('three failures in a row offer safe mode, a success clears the run',
      () async {
    final addons = AddonService(settingsService: settings);
    addTearDown(addons.dispose);

    addons.noteAddonFailure();
    addons.noteAddonFailure();
    expect(addons.shouldOfferSafeMode, isFalse,
        reason: 'two failures is noise, not a pattern');

    addons.noteAddonFailure();
    expect(addons.shouldOfferSafeMode, isTrue);

    addons.dismissSafeModeOffer();
    expect(addons.shouldOfferSafeMode, isFalse,
        reason: 'a dismissed offer stays down');

    addons.noteAddonSuccess();
    expect(addons.consecutiveFailures, 0);

    for (var i = 0; i < 3; i++) {
      addons.noteAddonFailure();
    }
    await settings.setSafeMode(true);
    expect(addons.shouldOfferSafeMode, isFalse,
        reason: 'safe mode already on is not an offer to turn it on');
  });
}
