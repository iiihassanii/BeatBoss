import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../shared/universal_image.dart';

const reflectBase = Color(0xff0a0d16);
const reflectLightBase = Color(0xffeef1f7);
Color reflectAccent(bool dark) =>
    dark ? const Color(0xff9fcef9) : const Color(0xff29527a);
Color reflectMuted(bool dark) =>
    dark ? const Color(0xffb6c3d4) : const Color(0xff495364);
Color reflectForeground(bool dark) =>
    dark ? Colors.white : const Color(0xff121928);

/// The same Reflect backdrop for Player Design and portrait Now Playing.
class ReflectArtworkBackdrop extends StatelessWidget {
  const ReflectArtworkBackdrop({
    super.key,
    required this.imageUrl,
    required this.dark,
    this.cropLetterbox = false,
    this.useDirectNetworkImage = false,
  });

  final String imageUrl;
  final bool dark;
  final bool cropLetterbox;
  final bool useDirectNetworkImage;

  Widget _placeholder() => const ColoredBox(
        color: Color(0xff273c4c),
        child: Center(
            child: Icon(Icons.music_note_rounded, color: Colors.white54)),
      );

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
        child: Stack(fit: StackFit.expand, children: [
      ColoredBox(color: dark ? reflectBase : reflectLightBase),
      ClipRect(
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Transform.scale(
            scale: 1.30,
            child: LayoutBuilder(builder: (context, bounds) {
              if (imageUrl.isEmpty) return _placeholder();
              final cacheWidth = artworkCacheWidth(context, bounds.maxWidth);
              if (useDirectNetworkImage && isRemoteImageUrl(imageUrl)) {
                final image = Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth,
                  errorBuilder: (_, __, ___) => _placeholder(),
                );
                return cropLetterbox
                    ? ClipRect(
                        child: Transform.scale(scale: 1.34, child: image))
                    : image;
              }
              return AppArtworkImage(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
                memCacheWidth: cacheWidth,
                errorWidget: (_, __, ___) => _placeholder(),
              );
            }),
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [
                    Color(0x2A0A1023),
                    Color(0x2B13142D),
                    Color(0xE80A0D16),
                    reflectBase
                  ]
                : const [
                    Color(0x60eef1f7),
                    Color(0x70eef1f7),
                    Color(0xe8eef1f7),
                    reflectLightBase,
                  ],
            stops: const [0, .41, .78, 1],
          ),
        ),
      ),
    ]));
  }
}

class ReflectControlsPanel extends StatelessWidget {
  const ReflectControlsPanel(
      {super.key,
      required this.dark,
      required this.padding,
      required this.child});

  final bool dark;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: dark
            ? (highContrast ? const Color(0xff121722) : const Color(0x8c353d50))
            : (highContrast ? Colors.white : const Color(0xc7fafbff)),
        border: Border.all(
            color: dark
                ? (highContrast ? Colors.white24 : Colors.white12)
                : Colors.black12),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
