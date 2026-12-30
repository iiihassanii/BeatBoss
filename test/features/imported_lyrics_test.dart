import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/imported_lyrics.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P10 imported lyrics stay local to a provider and song until restored', () async {
    final root = await Directory.systemTemp.createTemp('beatboss-import-');
    addTearDown(() async {
      await Hive.close();
      await root.delete(recursive: true);
    });
    Hive.init(root.path);
    Track song(String provider, String id) =>
        Track(id: id, addonId: provider, title: 'Demo', artist: 'Test');
    final original = song('a', 'one');
    const source = '[00:00]First line\n[00:02]Second line';
    await ImportedLyrics.save(original, source);
    expect(ImportedLyrics.has(original), isTrue);
    expect(await ImportedLyrics.read(song('b', 'one')), isNull);
    expect(await ImportedLyrics.read(song('a', 'two')), isNull);
    await Hive.close();
    Hive.init(root.path);
    expect(await ImportedLyrics.read(original), source);
    await expectLater(ImportedLyrics.save(original, '   '), throwsFormatException);
    await expectLater(ImportedLyrics.save(original, 'a\x00b'), throwsFormatException);
    expect(await ImportedLyrics.read(original), source);
    await ImportedLyrics.remove(original);
    expect(ImportedLyrics.has(original), isFalse);
    expect(await ImportedLyrics.read(original), isNull);
  });
}
