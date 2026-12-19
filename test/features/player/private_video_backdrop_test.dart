import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/features/player/widgets/private_video_backdrop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late PrivateVideoLibrary library;
  final track = Track(
      id: 'song-1', title: 'First Song', artist: 'An Artist', addonId: 'first');
  final otherSource = track.copyWith(addonId: 'second');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-private-video');
    library = PrivateVideoLibrary(directory: () async => dir.path);
  });
  tearDown(() async {
    library.dispose();
    await dir.delete(recursive: true);
  });

  test('private assignment survives restart without reusing another source ID',
      () async {
    final original = File('${dir.path}/original.mp4');
    await original.writeAsBytes([8, 7, 6]);
    await library.replace(track, XFile(original.path), validate: (f) async {
      expect(await f.readAsBytes(), [8, 7, 6]);
      expect(f.path, isNot(original.path));
    });
    expect(await library.pathFor(otherSource), isNull);
    final reopened = PrivateVideoLibrary(directory: () async => dir.path);
    final saved = await reopened.pathFor(track);
    expect(await File(saved!).readAsBytes(), [8, 7, 6]);
    await reopened.remove(track);
    expect(await reopened.pathFor(track), isNull);
    expect(await File(saved).exists(), isFalse);
    expect(await original.readAsBytes(), [8, 7, 6]);
    reopened.dispose();
  });

  test('failed or unsupported replacement leaves the old clip in place',
      () async {
    XFile clip(String name, int byte) {
      final file = File('${dir.path}/$name')..writeAsBytesSync([byte]);
      return XFile(file.path);
    }

    await library.replace(track, clip('working.mov', 1),
        validate: (_) async {});
    final oldPath = await library.pathFor(track);
    await expectLater(
      library.replace(track, clip('broken.mp4', 2), validate: (_) async {
        throw const PrivateVideoException('Unsupported media');
      }),
      throwsA(isA<PrivateVideoException>()),
    );
    await expectLater(
      library.replace(track, clip('not-video.txt', 3), validate: (_) async {}),
      throwsA(isA<PrivateVideoException>()),
    );
    expect(await library.pathFor(track), oldPath);
    expect(await File(oldPath!).readAsBytes(), [1]);
    await library.replace(track, clip('new.mp4', 4), validate: (_) async {});
    expect(await File(oldPath).exists(), isFalse);
    expect(await File((await library.pathFor(track))!).readAsBytes(), [4]);
  });
}
