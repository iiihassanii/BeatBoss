import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P10 repeated LRC tags expand in time order and keep real zero', () {
    final lines = AudioPlayerService.parseLyrics(
      '\uFEFF[ar:Demo]\r\n[00:12.50] [00:00] [00:12.500]Hook\r'
      '[00:06.1]Middle [live]\r\n',
    );
    expect(lines.map((line) => line.text), ['Hook', 'Middle [live]', 'Hook']);
    expect(lines.map((line) => line.timestamp.inMilliseconds), [0, 6100, 12500]);
    expect(lines.every((line) => line.hasTimestamp), isTrue);
  });

  test('P10 repeated enhanced lyrics shift word windows with each chorus', () {
    final lines = AudioPlayerService.parseLyrics(
      '[00:02][00:12]<00:02.10>Good <00:02.50>night\n[00:12.8]Close',
    );
    expect(lines.map((line) => line.text), ['Good night', 'Good night', 'Close']);
    expect(lines.first.words.first.start.inMilliseconds, 2100);
    expect(lines.first.words.last.end!.inMilliseconds, 3100);
    final repeat = lines[1];
    expect(repeat.words.first.start.inMilliseconds, 12100);
    expect(repeat.words.first.end!.inMilliseconds, 12500);
    expect(repeat.words.last.end!.inMilliseconds, 12800);
    expect(repeat.endTimestamp!.inMilliseconds, 12800);
  });

  test('P10 plain lyrics with BOM and legacy line endings remain untimed', () {
    final lines = AudioPlayerService.parseLyrics(
      '\uFEFFVerse one\r\rثاني سطر\r\nLast line',
    );
    expect(lines.map((line) => line.text), ['Verse one', 'ثاني سطر', 'Last line']);
    expect(lines.any((line) => line.hasTimestamp), isFalse);
  });

  test('P10 malformed numeric fields do not discard valid lines', () {
    final lines = AudioPlayerService.parseLyrics(
      '[99999999999999999999999999:00]Bad\n[00:03]Good',
    );
    expect(lines.single.text, 'Good');
  });
}
