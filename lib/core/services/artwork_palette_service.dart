import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../utils/platform_helper.dart';

/// A small least-recently-used map. Reading a key makes it the newest entry,
/// and adding past [capacity] drops the oldest one.
class LruCache<K, V> {
  final int capacity;
  final LinkedHashMap<K, V> _map = LinkedHashMap<K, V>();

  LruCache(this.capacity) : assert(capacity > 0);

  int get length => _map.length;

  bool containsKey(K key) => _map.containsKey(key);

  V? operator [](K key) {
    final value = _map.remove(key);
    if (value == null) return null;
    _map[key] = value;
    return value;
  }

  void operator []=(K key, V value) {
    _map.remove(key);
    _map[key] = value;
    while (_map.length > capacity) {
      _map.remove(_map.keys.first);
    }
  }

  V? remove(K key) => _map.remove(key);
}

/// Builds a [ColorScheme] from a track's artwork, so the player can take on
/// the colors of the cover. Results are cached (and shared between callers
/// asking for the same cover at the same time).
class ArtworkPaletteService {
  final LruCache<String, Future<ColorScheme?>> _cache = LruCache(30);

  final LruCache<String, Future<List<Color>?>> _backdrops = LruCache(30);
  final LruCache<String, List<Color>> _readyBackdrops = LruCache(30);

  /// Returns previously resolved cover tones without waiting a frame.
  List<Color>? cachedBackdropFor(String url) => _readyBackdrops[url];

  /// Actual cover tones for decorative backgrounds, not Material theme roles.
  Future<List<Color>?> backdropFor(String? url) {
    if (url == null || url.isEmpty) return Future.value(null);
    final cached = cachedBackdropFor(url);
    if (cached != null) return Future.value(cached);
    return _backdrops[url] ??= _buildBackdrop(url).then((palette) {
      _backdrops.remove(url);
      if (palette != null) _readyBackdrops[url] = palette;
      return palette;
    });
  }

  ImageProvider? _provider(String url) {
    final uri = Uri.tryParse(url);
    if (uri?.scheme == 'https' || uri?.scheme == 'http') {
      return CachedNetworkImageProvider(url, maxWidth: 64);
    }
    final path = uri?.scheme == 'file' ? uri!.toFilePath() : url;
    if (!PlatformHelper.fileExists(path)) return null;
    final local = PlatformHelper.buildLocalFileImage(path);
    return local is Image ? local.image : null;
  }

  Future<List<Color>?> _buildBackdrop(String url) async {
    try {
      final provider = _provider(url);
      if (provider == null) return null;
      final stream = ResizeImage(provider, width: 48, height: 48)
          .resolve(ImageConfiguration.empty);
      final loaded = Completer<ImageInfo>();
      late final ImageStreamListener listener;
      listener = ImageStreamListener((image, _) {
        if (loaded.isCompleted) {
          image.dispose();
        } else {
          loaded.complete(image);
        }
      }, onError: (Object error, StackTrace? stack) {
        if (!loaded.isCompleted) loaded.completeError(error, stack);
      });
      final request = loaded.future.timeout(const Duration(seconds: 6));
      stream.addListener(listener);
      final ImageInfo image;
      try {
        image = await request;
      } finally {
        stream.removeListener(listener);
      }
      try {
        final data = await image.image
            .toByteData(format: ui.ImageByteFormat.rawStraightRgba);
        return data == null ? null : backdropColorsFromRgba(data);
      } finally {
        image.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  /// The scheme for the image at [url], or null when there is no image or it
  /// can't be loaded. Never throws.
  Future<ColorScheme?> schemeFor(String? url, Brightness brightness) {
    if (url == null || url.isEmpty) return Future.value(null);
    final key = '$url|${brightness.name}';
    final cached = _cache[key];
    if (cached != null) return cached;

    final future = _build(url, brightness).then((scheme) {
      // Don't keep failures: the network may be back next time.
      if (scheme == null) _cache.remove(key);
      return scheme;
    });
    _cache[key] = future;
    return future;
  }

  Future<ColorScheme?> _build(String url, Brightness brightness) async {
    try {
      final provider = _provider(url);
      if (provider == null) return null;
      return await ColorScheme.fromImageProvider(
        provider: ResizeImage(provider, width: 32, height: 32),
        brightness: brightness,
      );
    } catch (e) {
      print('ArtworkPaletteService: no palette for $url ($e)');
      return null;
    }
  }
}

/// Population-based tonal swatches. Averaging within tonal bands preserves
/// the art's cast without letting a tiny saturated detail recolor the screen.
/// Order: prominent midtone, lifted/shadow hue, highlight, deep background.
List<Color>? backdropColorsFromRgba(ByteData rgba) {
  final tones = List.generate(3, (_) => <int>[0, 0, 0, 0]);
  for (var i = 0; i + 3 < rgba.lengthInBytes; i += 4) {
    if (rgba.getUint8(i + 3) < 160) continue;
    final r = rgba.getUint8(i),
        g = rgba.getUint8(i + 1),
        b = rgba.getUint8(i + 2);
    final luma = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    final tone = tones[luma < 61
        ? 0
        : luma < 151
            ? 1
            : 2];
    tone[0] += r;
    tone[1] += g;
    tone[2] += b;
    tone[3]++;
  }
  final count = tones.fold(0, (sum, tone) => sum + tone[3]);
  if (count == 0) return null;
  Color average(List<int> t) => Color.fromARGB(
      255, (t[0] / t[3]).round(), (t[1] / t[3]).round(), (t[2] / t[3]).round());
  final popular = tones.reduce((a, b) => a[3] >= b[3] ? a : b);
  final baseline = average(popular);
  Color band(int i, Color fallback) =>
      tones[i][3] >= count * 0.07 ? average(tones[i]) : fallback;
  final mid = band(1, baseline);
  final low = band(0, mid);
  final high = band(2, mid);
  Color tone(Color color, double target, double blend) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(hsl.lightness + (target - hsl.lightness) * blend)
        .withSaturation(hsl.saturation.clamp(0.0, 0.78))
        .toColor();
  }

  return List.unmodifiable([
    tone(mid, 0.42, 0.62),
    tone(Color.lerp(low, mid, 0.38)!, 0.29, 0.68),
    tone(Color.lerp(mid, high, 0.70)!, 0.67, 0.69),
    tone(low, 0.11, 0.86),
  ]);
}
