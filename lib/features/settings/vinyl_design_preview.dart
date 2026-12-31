import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../player/widgets/now_playing_vinyl.dart';
import 'settings_track_preview.dart';

class VinylDesignPreview extends StatelessWidget {
  const VinylDesignPreview({super.key, required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final gold = dark ? const Color(0xfff4dbbb) : const Color(0xff44232b);
    final muted = dark ? const Color(0xffc9b1a6) : const Color(0xff6b4151);
    final example = identical(track, SettingsTrackPreview.example);
    final progress = example ? .16 : 0.0;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: vinylBackdrop(dark, null)),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
            left: 20,
            right: 20,
            top: 13,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('9:41',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: gold)),
                  Row(children: [
                    Icon(Icons.signal_cellular_alt, color: gold, size: 11),
                    SizedBox(width: 4),
                    Icon(Icons.wifi, color: gold, size: 12),
                    SizedBox(width: 4),
                    Icon(Icons.battery_full, color: gold, size: 13)
                  ]),
                ])),
        Positioned(
            top: 53,
            left: 29,
            right: 29,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(CupertinoIcons.chevron_down, color: gold, size: 20),
                  Container(
                      width: 37,
                      height: 4,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: gold.withValues(alpha: .44))),
                  Icon(Icons.graphic_eq_rounded, color: gold, size: 23),
                ])),
        Positioned(
            top: 108,
            left: 0,
            right: 0,
            child: Text('N O W   P L A Y I N G',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: muted, fontSize: 11, fontWeight: FontWeight.w700))),
        Positioned(
            top: 146,
            left: 14,
            right: 14,
            height: 355,
            child: NowPlayingVinyl(
              artwork: SettingsPreviewCover(track: track),
              playing: false,
            )),
        Positioned(
            bottom: 232,
            left: 24,
            right: 24,
            child: Column(children: [
              Text(track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: gold,
                      fontSize: 29,
                      height: 1.04,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: muted, fontSize: 15)),
            ])),
        Positioned(
            bottom: 171,
            left: 35,
            right: 35,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(alignment: Alignment.centerLeft, children: [
                    Container(
                        height: 3,
                        decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xff604450)
                                : const Color(0xffbe8f9d),
                            borderRadius: BorderRadius.circular(4))),
                    FractionallySizedBox(
                        widthFactor: progress,
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                                width: 15,
                                height: 15,
                                decoration: BoxDecoration(
                                    color: const Color(0xffb34b5c),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: gold, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                          color: gold.withValues(alpha: .46),
                                          blurRadius: 9)
                                    ])))),
                  ]),
                  const SizedBox(height: 7),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                            SettingsTrackPreview.time(
                                (progress * (track.duration ?? 184)).round()),
                            style: TextStyle(color: muted, fontSize: 11)),
                        if (track.duration != null)
                          Text(SettingsTrackPreview.time(track.duration!),
                              style: TextStyle(color: muted, fontSize: 11)),
                      ]),
                ])),
        Positioned(
            bottom: 79,
            left: 28,
            right: 28,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(CupertinoIcons.shuffle, color: muted, size: 23),
                  _round(CupertinoIcons.backward_end_fill, 46, 21, dark),
                  _round(CupertinoIcons.play_fill, 72, 29, dark),
                  _round(CupertinoIcons.forward_end_fill, 46, 21, dark),
                  Icon(CupertinoIcons.repeat, color: muted, size: 23),
                ])),
        Positioned(
            bottom: 43,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.lyrics_outlined, color: muted, size: 17),
              SizedBox(width: 8),
              Text('Lyrics', style: TextStyle(color: muted, fontSize: 12)),
              SizedBox(width: 39),
              Icon(Icons.queue_music, color: muted, size: 20),
              SizedBox(width: 8),
              Text('Queue', style: TextStyle(color: muted, fontSize: 12)),
            ])),
        Positioned(
            bottom: 10,
            left: 125,
            right: 125,
            child: Container(
                height: 4,
                decoration: BoxDecoration(
                    color: dark ? Colors.white38 : const Color(0xffa68991),
                    borderRadius: BorderRadius.circular(9)))),
      ]),
    );
  }

  Widget _round(IconData icon, double diameter, double size, bool dark) =>
      Container(
        alignment: Alignment.center,
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: dark
                    ? const [Color(0xff513e44), Color(0xff241f27)]
                    : const [Color(0xfffff7f0), Color(0xffecd0d5)]),
            border: Border.all(
                color:
                    dark ? const Color(0xff78616a) : const Color(0xffbd909e))),
        child: Icon(icon,
            color: dark ? const Color(0xfff4dbbb) : const Color(0xff542b37),
            size: size),
      );
}
