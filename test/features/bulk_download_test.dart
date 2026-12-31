import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/download_manager_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// P09-04: a bulk action must not duplicate media. A playlist that is partly
/// downloaded already has those files, so asking for the whole playlist again
/// transfers only what is missing and leaves the existing file alone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-bulk-download-');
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
    await settings.setDownloadLocation(dir.path);
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('a track already on disk is not transferred again', () async {
    final file = File('${dir.path}/Studio Demo - Night Signals.flac')
      ..writeAsStringSync('already here');
    await settings.registerDownload(
      'already-there',
      file.path,
      track: Track(id: 'already-there', title: 'Night Signals', artist: 'Studio Demo'),
    );
    final before = file.statSync().modified;

    final service = DownloadManagerService(settingsService: settings);
    addTearDown(service.dispose);

    var completed = 0;
    final result = await service.downloadTrack(
      track: Track(id: 'already-there', title: 'Night Signals', artist: 'Studio Demo'),
      // Unreachable on purpose: a transfer attempt would fail, so a true
      // result proves the file was reused rather than fetched.
      streamUrl: 'https://example.invalid/never-fetched.flac',
      onComplete: (_, __) => completed++,
    );

    expect(result, isTrue);
    expect(completed, 1);
    expect(file.readAsStringSync(), 'already here');
    expect(file.statSync().modified, before);
    expect(settings.individualDownloadIds, contains('already-there'),
        reason: 'asking for it individually still records that ownership');
    expect(service.retryRemaining('already-there'), 3,
        reason: 'no attempt was spent on a file that was already there');
  });
}
