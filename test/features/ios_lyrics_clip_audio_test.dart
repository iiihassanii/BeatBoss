import 'dart:io';
import 'dart:typed_data';

import 'package:beatboss/core/services/ios_lyrics_clip_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory scratch;

  setUp(() async {
    scratch = await Directory.systemTemp.createTemp('beatboss_lyrics_test_');
  });
  tearDown(() async {
    await scratch.delete(recursive: true);
  });

  test(
    'WebM/Opus labeled M4A exports the selected excerpt as PCM WAV',
    () async {
      final mislabeled = await File('test/fixtures/lyrics_audio/two_tones.webm')
          .copy('${scratch.path}/bad_extension.m4a');
      final clip = await prepareIosLyricsAudioClip(
        inputPath: mislabeled.path,
        scratchPath: scratch.path,
        startMs: 2300,
        durationMs: 1500,
      );
      final bytes = await clip.readAsBytes();
      final data = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 16)), 'WAVEfmt ');
      expect(data.getUint16(20, Endian.little), 1); // PCM
      expect(data.getUint16(22, Endian.little), 2); // stereo
      expect(data.getUint32(24, Endian.little), 48000);
      final size = data.getUint32(40, Endian.little);
      expect(bytes.length, size + 44);
      expect(size / (48000 * 4), closeTo(1.5, 0.04));

      // Check the first 100 ms of audio. Ignoring the seek would read the
      // 330 Hz intro (66 crossings), not the 880 Hz excerpt (176 crossings).
      var crossings = 0;
      for (var i = 48; i < 44 + 19200; i += 4) {
        final previous = data.getInt16(i - 4, Endian.little);
        final current = data.getInt16(i, Endian.little);
        if ((previous < 0) != (current < 0)) crossings++;
      }
      expect(crossings, closeTo(176, 4));
      expect(await File('${scratch.path}/clip.pcm').exists(), isFalse);
    },
  );

  test('a non-audio HTTP body never becomes a WAV', () async {
    final bogus = await File('${scratch.path}/track.media')
        .writeAsString('<html>Unexpected response</html>');
    await expectLater(
      prepareIosLyricsAudioClip(
        inputPath: bogus.path,
        scratchPath: scratch.path,
        startMs: 0,
        durationMs: 1500,
      ),
      throwsFormatException,
    );
    expect(await File('${scratch.path}/clip.wav').exists(), isFalse);
  });
}
