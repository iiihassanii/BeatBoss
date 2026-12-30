import 'dart:io';
import 'package:beatboss/features/lyrics/lyrics_tools.dart';
import 'package:flutter/material.dart';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/imported_lyrics.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P10 edits preserve repeated tags, metadata, whitespace and word times', () {
    const source = '[ar:Demo]\r\n[00:00][00:08]<00:00.1>We  <00:01>go!\r\n'
        '\r\n[00:11]  First line  \n';
    final draft = ImportedLyricsDraft(source);
    expect(draft.render(), source);
    expect(draft.length, 2);
    expect(draft.words(0), ['We', 'go!']);
    draft.update(0, ['We', 'stay!']);
    draft.update(1, ['New line']);
    expect(draft.render(),
        source.replaceFirst('go!', 'stay!').replaceFirst('First line', 'New line'));
    for (final invalid in ['', '\n', '[03:00]Other', '<00:00>time']) {
      expect(() => draft.update(1, [invalid]), throwsFormatException);
    }
    draft.update(1, ['First line']);
    draft.update(0, ['We', 'go!']);
    expect(draft.changed, isFalse);
    expect(draft.render(), source);
  });

  testWidgets('P10 lyric search maps translated and Arabic matches to source rows',
      (tester) async {
    int? selected;
    final lines = [
      LyricLine(timestamp: Duration.zero, text: 'Intro'),
      LyricLine(timestamp: const Duration(seconds: 3), text: 'آخِر اللّيل'),
      LyricLine(timestamp: const Duration(seconds: 7), text: 'Good night'),
    ];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          selected = await Navigator.of(context).push<int>(
            MaterialPageRoute<int>(builder: (_) => LyricsFinder(
              lines: lines, display: const ['Intro', 'Late', 'Evening'],
            )),
          );
        },
        child: const Text('Find'),
      ),
    ))));
    await tester.tap(find.text('Find'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'اخر الليل');
    await tester.pumpAndSettle();
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('Intro'), findsNothing);
    await tester.enterText(find.byType(TextField), 'EVENING');
    await tester.pumpAndSettle();
    expect(selected, isNull);
    await tester.tap(find.text('Evening'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });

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
    expect(await ImportedLyrics.replaceIfCurrent(original, source, 'New text'), isTrue);
    expect(await ImportedLyrics.replaceIfCurrent(original, source, 'Stale'), isFalse);
    expect(await ImportedLyrics.read(original), 'New text');
    await ImportedLyrics.remove(original);
    expect(await ImportedLyrics.replaceIfCurrent(original, 'New text', 'Stale'), isFalse);
    expect(ImportedLyrics.has(original), isFalse);
    expect(await ImportedLyrics.read(original), isNull);
  });
}
