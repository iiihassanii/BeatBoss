@DefaultAsset('package:mpv_audio_kit/libmpv')
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

// Use the same bundled libmpv that BeatBoss uses for playback. Its client API
// lets us decode in a separate headless instance without touching the player,
// the OS media session or the device audio output.
@Native<Pointer<Void> Function()>(symbol: 'mpv_create')
external Pointer<Void> _mpvCreate();

@Native<Int32 Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>)>(
  symbol: 'mpv_set_option_string',
)
external int _mpvSetOption(
  Pointer<Void> handle,
  Pointer<Utf8> key,
  Pointer<Utf8> value,
);

@Native<Int32 Function(Pointer<Void>)>(symbol: 'mpv_initialize')
external int _mpvInitialize(Pointer<Void> handle);

@Native<Int32 Function(Pointer<Void>, Pointer<Pointer<Utf8>>)>(
  symbol: 'mpv_command',
)
external int _mpvCommand(Pointer<Void> handle, Pointer<Pointer<Utf8>> args);

@Native<Pointer<_MpvEvent> Function(Pointer<Void>, Double)>(
  symbol: 'mpv_wait_event',
)
external Pointer<_MpvEvent> _mpvWaitEvent(Pointer<Void> handle, double seconds);

@Native<Void Function(Pointer<Void>)>(symbol: 'mpv_terminate_destroy')
external void _mpvDestroy(Pointer<Void> handle);

// Layouts and constants from libmpv's public client.h.
final class _MpvEvent extends Struct {
  @Int32()
  external int id;
  @Int32()
  external int error;
  @Uint64()
  external int replyUserdata;
  external Pointer<Void> data;
}

final class _MpvEndFile extends Struct {
  @Int32()
  external int reason;
  @Int32()
  external int error;
}

const _endFile = 7;
const _shutdown = 1;
const _eof = 0;
const _sampleRate = 48000;
const _channels = 2;
const _sampleBytes = 2;
const _frameBytes = _channels * _sampleBytes;
const _byteRate = _sampleRate * _frameBytes;

/// Decodes only the selected excerpt of a local audio file to an Apple-readable
/// PCM WAV. The caller owns the private scratch directory and removes it once
/// the native MP4 muxer finishes. Input is probed by content, not extension.
Future<File> prepareIosLyricsAudioClip({
  required String inputPath,
  required String scratchPath,
  required int startMs,
  required int durationMs,
}) async {
  if (startMs < 0 || durationMs < 1 || durationMs > 120000) {
    throw const FormatException('Invalid lyrics audio clip range.');
  }
  final input = File(inputPath).absolute;
  if (!await input.exists() || await input.length() == 0) {
    throw const FormatException('The audio file is missing or empty.');
  }
  final rawPath = '$scratchPath${Platform.pathSeparator}clip.pcm';
  final wav = File('$scratchPath${Platform.pathSeparator}clip.wav');
  // mpv_wait_event is blocking; never run it on the Flutter UI isolate.
  final path = input.path;
  await Isolate.run(() => _decodeClip(path, rawPath, startMs, durationMs));

  final raw = File(rawPath);
  if (!await raw.exists()) {
    throw const FormatException('No audio was decoded for these lyrics.');
  }
  final size = await raw.length();
  // Allow a small packet-rounding margin, but never send an oversized clip
  // to AVFoundation or permit a header that describes a partial PCM frame.
  final maximum = ((durationMs + 100) * _byteRate) ~/ 1000;
  if (size < _frameBytes || size % _frameBytes != 0 || size > maximum) {
    throw const FormatException('Could not prepare audio for these lyrics.');
  }
  final sink = wav.openWrite();
  try {
    sink.add(_pcmWaveHeader(size));
    await sink.addStream(raw.openRead());
  } finally {
    await sink.close();
  }
  await raw.delete();
  return wav;
}

void _decodeClip(String path, String rawPath, int startMs, int durationMs) {
  final handle = _mpvCreate();
  if (handle == nullptr) {
    throw const FormatException('The audio decoder is unavailable.');
  }
  try {
    using((arena) {
      Pointer<Utf8> str(String value) => value.toNativeUtf8(allocator: arena);
      final options = {
        'config': 'no',
        'video': 'no',
        'audio-display': 'no',
        // Disable automatic files/playlists and opening resources referenced by
        // a downloaded payload. The only input is the already-local file.
        'autoload-files': 'no',
        'access-references': 'no',
        'demuxer-lavf-o': 'protocol_whitelist=file',
        'ao': 'pcm',
        'ao-pcm-file': rawPath,
        'ao-pcm-waveheader': 'no',
        'untimed': 'yes',
        'audio-channels': 'stereo',
        'audio-samplerate': '$_sampleRate',
        'audio-format': 's16',
        'hr-seek': 'always',
        // MP3 and other codecs can need earlier packets to decode the first
        // samples after a seek (e.g. the MP3 bit reservoir).
        'hr-seek-demuxer-offset': '0.5',
        'start': (startMs / 1000).toStringAsFixed(3),
        'length': (durationMs / 1000).toStringAsFixed(3),
        'stop-playback-on-init-failure': 'yes',
      };
      for (final option in options.entries) {
        if (_mpvSetOption(handle, str(option.key), str(option.value)) < 0) {
          throw const FormatException('The audio decoder is unavailable.');
        }
      }
      if (_mpvInitialize(handle) < 0) {
        throw const FormatException('The audio decoder is unavailable.');
      }
      final args = arena<Pointer<Utf8>>(3);
      args[0] = str('loadfile');
      args[1] = str(path);
      args[2] = nullptr;
      if (_mpvCommand(handle, args) < 0) {
        throw const FormatException('Could not open the track audio.');
      }
    });
    final clock = Stopwatch()..start();
    while (clock.elapsed < const Duration(seconds: 30)) {
      final event = _mpvWaitEvent(handle, 0.25).ref;
      if (event.id == _endFile) {
        final end = event.data.cast<_MpvEndFile>().ref;
        if (end.reason == _eof && end.error >= 0) return;
        throw const FormatException(
          'Could not decode the selected audio. Try another part of the song.',
        );
      }
      if (event.id == _shutdown) break;
    }
    throw const FormatException('Preparing the audio clip did not finish.');
  } finally {
    // The audio output is flushed and closed before Dart opens the PCM file.
    _mpvDestroy(handle);
  }
}

Uint8List _pcmWaveHeader(int size) {
  final bytes = Uint8List(44);
  final header = ByteData.sublistView(bytes);
  bytes.setAll(0, 'RIFF'.codeUnits);
  header.setUint32(4, size + 36, Endian.little);
  bytes.setAll(8, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // WAVE_FORMAT_PCM
  header.setUint16(22, _channels, Endian.little);
  header.setUint32(24, _sampleRate, Endian.little);
  header.setUint32(28, _byteRate, Endian.little);
  header.setUint16(32, _frameBytes, Endian.little);
  header.setUint16(34, _sampleBytes * 8, Endian.little);
  bytes.setAll(36, 'data'.codeUnits);
  header.setUint32(40, size, Endian.little);
  return bytes;
}
