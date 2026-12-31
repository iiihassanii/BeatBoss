import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/utils/app_toast.dart';
import '../shared/universal_image.dart';
import 'artwork_theme.dart';

Future<void> showNowPlayingStory(BuildContext context, Track track) =>
    showDialog<void>(
        context: context, builder: (_) => _StoryDialog(track: track));

class _StoryDialog extends StatefulWidget {
  const _StoryDialog({required this.track});
  final Track track;

  @override
  State<_StoryDialog> createState() => _StoryDialogState();
}

class _StoryDialogState extends State<_StoryDialog> {
  final _card = GlobalKey();
  bool _busy = false;

  Future<void> _share(BuildContext buttonContext) async {
    if (_busy) return;
    final box = buttonContext.findRenderObject() as RenderBox?;
    final anchor =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final card =
          _card.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final bytes = await captureStoryPng(card);
      if (!mounted) return;
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: const ['BeatBoss-Story.png'],
        sharePositionOrigin: anchor,
      ));
    } catch (_) {
      if (mounted)
        AppToast.show(context, 'Could not share the story image.',
            isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Share now playing'),
        content: SizedBox(
          width: 340,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.59),
            child: Center(
                child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: RepaintBoundary(
                        key: _card,
                        child: NowPlayingStoryCard(track: widget.track)))),
          ),
        ),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Close')),
          Builder(
              builder: (buttonContext) => FilledButton.icon(
                  onPressed: _busy ? null : () => _share(buttonContext),
                  icon: const Icon(Icons.ios_share),
                  label: Text(_busy ? 'Preparing…' : 'Share image'))),
        ],
      );
}

Future<Uint8List> captureStoryPng(RenderRepaintBoundary boundary) async {
  final preview =
      await boundary.toImage(pixelRatio: 1080 / boundary.size.width);
  try {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
        preview,
        Rect.fromLTWH(
            0, 0, preview.width.toDouble(), preview.height.toDouble()),
        const Rect.fromLTWH(0, 0, 1080, 1920),
        Paint()..filterQuality = FilterQuality.high);
    final picture = recorder.endRecording();
    try {
      final output = await picture.toImage(1080, 1920);
      try {
        return (await output.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
      } finally {
        output.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    preview.dispose();
  }
}

class NowPlayingStoryCard extends StatelessWidget {
  const NowPlayingStoryCard({super.key, required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) => ArtworkTheme(
        imageUrl: track.displayImage,
        enabled: true,
        builder: (context, scheme) => LayoutBuilder(builder: (context, bounds) {
          final unit = bounds.maxWidth / 360;
          final tint =
              Color.lerp(const Color(0xFF22263A), scheme.primary, 0.31)!;
          final accent =
              Color.lerp(const Color(0xFFC1E9FF), scheme.tertiary, 0.28)!;
          TextStyle type(double size,
                  {FontWeight weight = FontWeight.w600,
                  Color color = Colors.white,
                  double spacing = 0}) =>
              TextStyle(
                  fontFamily: 'LexendDeca',
                  fontFamilyFallback: const ['PlexArabic', 'NotoNaskhArabic'],
                  color: color,
                  fontSize: size * unit,
                  fontWeight: weight,
                  letterSpacing: spacing * unit,
                  height: 1.2);
          final placeholder =
              Icon(Icons.graphic_eq, size: 74 * unit, color: accent);
          return MediaQuery.withNoTextScaling(
              child: DecoratedBox(
            decoration: BoxDecoration(
                gradient: RadialGradient(
              center: const Alignment(-0.86, -0.76),
              radius: 1.37,
              colors: [tint, const Color(0xFF10121D), const Color(0xFF080910)],
            )),
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: 42 * unit, vertical: 80 * unit),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NOW PLAYING',
                        style: type(12, color: accent, spacing: 2.6)),
                    SizedBox(height: 24 * unit),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(18 * unit),
                        child: AspectRatio(
                            aspectRatio: 1,
                            child: ColoredBox(
                                color: tint,
                                child: track.displayImage.isEmpty
                                    ? placeholder
                                    : AppArtworkImage(
                                        imageUrl: track.displayImage,
                                        fit: BoxFit.cover,
                                        memCacheWidth: 1080,
                                        placeholder: (_, __) => placeholder,
                                        errorWidget: (_, __, ___) =>
                                            placeholder)))),
                    SizedBox(height: 21 * unit),
                    Text(track.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type(28, weight: FontWeight.w700)),
                    SizedBox(height: 6 * unit),
                    Text(track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type(17, color: Colors.white70)),
                    const Spacer(),
                    Row(children: [
                      Icon(Icons.graphic_eq_rounded,
                          color: accent, size: 18 * unit),
                      SizedBox(width: 7 * unit),
                      Text('BeatBoss', style: type(14, color: accent)),
                    ]),
                  ]),
            ),
          ));
        }),
      );
}
