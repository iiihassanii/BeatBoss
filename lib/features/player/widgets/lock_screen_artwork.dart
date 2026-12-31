import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/platform_helper.dart';
import 'particle_orb_visualizer.dart';

/// Creates an image for the existing iOS Now Playing artwork field. The app
/// uploads nothing and keeps the generated image in memory only.
class LockScreenArtwork {
  static const _pixels = 640;
  static const _fallbackSeed = Color(0xFF7365CE);

  static ImageProvider? coverProviderFor(String cover) {
    if (cover.isEmpty) return null;
    final uri = Uri.tryParse(cover);
    if (uri?.scheme == 'https' || uri?.scheme == 'http') {
      return CachedNetworkImageProvider(cover, maxWidth: 512);
    }
    if (uri != null && uri.hasScheme && uri.scheme != 'file') return null;
    final path = uri?.scheme == 'file' ? uri!.toFilePath() : cover;
    if (!PlatformHelper.fileExists(path)) return null;
    final image = PlatformHelper.buildLocalFileImage(path, cacheWidth: 512);
    return image is Image ? image.image : null;
  }

  static Future<Uint8List?> compose({
    required ImageProvider provider,
    required VisualizerBackdropStyle style,
    required bool useCoverColors,
    required double strength,
  }) async {
    ImageInfo? info;
    ui.Picture? picture;
    ui.Image? composite;
    try {
      info = await _load(provider);
      final fallback = ColorScheme.fromSeed(
          seedColor: _fallbackSeed, brightness: Brightness.dark);
      final scheme = useCoverColors || style == VisualizerBackdropStyle.cover
          ? await ColorScheme.fromImageProvider(
                  provider: provider, brightness: Brightness.dark)
              .timeout(const Duration(seconds: 2), onTimeout: () => fallback)
          : fallback;
      final cover = info.image;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size.square(640.0);
      paintStaticVisualizerBackdrop(canvas, size,
          scheme: scheme,
          style: style,
          strength: strength,
          coverColors: useCoverColors);
      final artWidth = cover.width.toDouble();
      final artHeight = cover.height.toDouble();
      const centerSize = _pixels * 0.68;
      final fitted = applyBoxFit(BoxFit.contain, Size(artWidth, artHeight),
          const Size.square(centerSize));
      final artRect =
          Alignment.center.inscribe(fitted.destination, Offset.zero & size);
      final rounded =
          RRect.fromRectAndRadius(artRect, const Radius.circular(17));
      canvas.drawRRect(
          rounded.shift(const Offset(0, 5)),
          Paint()
            ..color = const Color(0xBB000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
      canvas.save();
      canvas.clipRRect(rounded);
      canvas.drawImageRect(cover, Rect.fromLTWH(0, 0, artWidth, artHeight),
          artRect, Paint()..filterQuality = FilterQuality.medium);
      canvas.restore();
      picture = recorder.endRecording();
      composite = await picture.toImage(_pixels, _pixels);
      final data = await composite.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null; // Normal album artwork stays in place if rendering fails.
    } finally {
      info?.dispose();
      composite?.dispose();
      picture?.dispose();
    }
  }

  static Future<ImageInfo> _load(ImageProvider provider) {
    final result = Completer<ImageInfo>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    final timeout = Timer(const Duration(seconds: 8), () {
      stream.removeListener(listener);
      if (!result.isCompleted)
        result.completeError(TimeoutException('Cover unavailable'));
    });
    listener = ImageStreamListener((info, _) {
      timeout.cancel();
      stream.removeListener(listener);
      if (!result.isCompleted) {
        result.complete(info);
      } else {
        info.dispose();
      }
    }, onError: (error, stack) {
      timeout.cancel();
      stream.removeListener(listener);
      if (!result.isCompleted) result.completeError(error, stack);
    });
    stream.addListener(listener);
    return result.future;
  }
}
