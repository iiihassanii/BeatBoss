import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/services/history_service.dart';
import '../shared/universal_image.dart';

/// A display-only view of the same listening history shown on Home. These
/// previews do not start a second player or write to the listening history.
abstract final class SettingsTrackPreview {
  static final example = Track(
    id: 'mZFcF2xI1LI',
    title: 'Monkeys Spinning Monkeys',
    artist: 'Kevin MacLeod',
    duration: 125,
    albumCover: 'https://i.ytimg.com/vi/mZFcF2xI1LI/hqdefault.jpg',
  );

  static Track of(BuildContext context) =>
      context.select<HistoryService?, Track?>(
          (history) => history?.recentlyPlayed.firstOrNull) ??
      example;

  static String time(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class SettingsPreviewCover extends StatelessWidget {
  const SettingsPreviewCover({super.key, required this.track});

  final Track track;

  Widget _placeholder() => const ColoredBox(
      color: Color(0xff273c4c),
      child:
          Center(child: Icon(Icons.music_note_rounded, color: Colors.white54)));

  @override
  Widget build(BuildContext context) {
    final imageUrl = track.displayImage;
    if (imageUrl.isEmpty) return _placeholder();
    return LayoutBuilder(builder: (context, bounds) {
      final cacheWidth = artworkCacheWidth(context, bounds.maxWidth);
      if (isRemoteImageUrl(imageUrl)) {
        // The example uses the official YouTube thumbnail, which has black
        // letterboxing. Crop the letterbox only on that known image.
        final image = Image.network(
          imageUrl,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: cacheWidth,
          errorBuilder: (_, error, stack) => _placeholder(),
        );
        return identical(track, SettingsTrackPreview.example)
            ? ClipRect(child: Transform.scale(scale: 1.34, child: image))
            : image;
      }
      return AppArtworkImage(
        imageUrl: imageUrl,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: cacheWidth,
        errorWidget: (_, url, error) => _placeholder(),
      );
    });
  }
}

/// Display frame with an iPhone-style bezel, camera cutout and side keys.
class SettingsPreviewIphone extends StatelessWidget {
  const SettingsPreviewIphone(
      {super.key, required this.child, this.highlight, this.compact = false});

  final Widget child;
  final Color? highlight;
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, bounds) {
        final w = bounds.maxWidth;
        final r = w * .124;
        final border = w * .024;
        return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
          for (final (left, y, h) in [
            (true, .17, .026),
            (true, .228, .048),
            (true, .292, .048),
            (false, .256, .071)
          ])
            Positioned(
                top: bounds.maxHeight * y,
                left: left ? -1.5 : null,
                right: left ? null : -1.5,
                child: Container(
                    width: 3.3,
                    height: bounds.maxHeight * h,
                    decoration: BoxDecoration(
                        color: const Color(0xff4f5968),
                        borderRadius: BorderRadius.circular(2)))),
          DecoratedBox(
              decoration: BoxDecoration(
                  color: const Color(0xff090b0f),
                  borderRadius: BorderRadius.circular(r),
                  border: Border.all(
                      color: highlight ?? const Color(0xff6b7482),
                      width: compact ? .65 : 1.2),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x30081120),
                        blurRadius: 13,
                        offset: Offset(0, 5))
                  ]),
              child: Padding(
                  padding: EdgeInsets.all(border),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(r - border),
                      child: MediaQuery.withNoTextScaling(child: child)))),
          Positioned(
              top: w * .045,
              left: w * .37,
              right: w * .37,
              child: IgnorePointer(
                  child: Container(
                      height: w * .064,
                      decoration: BoxDecoration(
                          color: const Color(0xff020305),
                          border: Border.all(
                              color: const Color(0xff20252b), width: .6),
                          borderRadius: BorderRadius.circular(w * .04)),
                      alignment: const Alignment(.72, 0),
                      child: Container(
                          width: w * .016,
                          height: w * .016,
                          decoration: const BoxDecoration(
                              color: Color(0xff202735),
                              shape: BoxShape.circle))))),
        ]);
      });
}
