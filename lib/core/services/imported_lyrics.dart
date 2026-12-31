import 'dart:convert';

import 'package:crypto/crypto.dart';
import '../models/models.dart';
import '../utils/hive/hive_provider.dart';

/// Local, song-scoped overrides. Never write to the picked file or sidecar.
class ImportedLyrics {
  static const _box = 'beatboss_imported_lyrics_v1';
  static const maxBytes = 512 * 1024;

  static String key(Track track) {
    if (track.id.trim().isEmpty) throw const FormatException();
    return sha256.convert(utf8.encode(jsonEncode([track.addonId, track.id]))).toString();
  }

  static bool has(Track? track) => track != null && track.id.trim().isNotEmpty &&
      Hive.isBoxOpen(_box) && Hive.box(_box).containsKey(key(track));

  static Future<String?> read(Track track) async {
    if (track.id.trim().isEmpty) return null;
    final box = await Hive.openBox(_box);
    final value = box.get(key(track));
    return value is String ? value : null;
  }

  static void _validate(String source) {
    if (source.trim().isEmpty || source.contains('\x00') ||
        utf8.encode(source).length > maxBytes) {
      throw const FormatException();
    }
  }

  static Future<void> save(Track track, String source) async {
    _validate(source);
    final box = await Hive.openBox(_box);
    await box.put(key(track), source);
  }

  /// A removed or replaced import must never be recreated by a stale editor.
  static Future<bool> replaceIfCurrent(
      Track track, String original, String revised) async {
    _validate(revised);
    final box = await Hive.openBox(_box);
    final id = key(track);
    if (box.get(id) != original) return false;
    await box.put(id, revised);
    return true;
  }

  static Future<void> remove(Track track) async {
    final box = await Hive.openBox(_box);
    await box.delete(key(track));
  }
}
