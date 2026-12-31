import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/home_layout.dart';
import '../../../core/models/models.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/cover_frame.dart';
import '../../shared/media_card.dart';
import 'home_header.dart';

/// The same header and recent music presentation for Home and the draft.
class HomeFeature extends StatelessWidget {
  const HomeFeature({
    super.key, required this.layout, required this.tracks,
    required this.openTrack, required this.openTab, required this.openDownloads,
    required this.playlists, required this.downloads,
  });

  final HomeLayout layout;
  final List<Track> tracks;
  final ValueChanged<int> openTrack, openTab;
  final VoidCallback openDownloads;
  final int playlists, downloads;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final radius = BorderRadius.circular(CoverFrame.radius(settings.uiStyle, settings.cardRadius));
    final s = AppStrings.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;

    Widget art(Track t) => CoverArt(imageUrl: t.displayImage, seed: t.title);
    Widget tile(int index, {bool minimal = false}) {
      final track = tracks[index];
      return ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: () => openTrack(index),
        leading: minimal ? Text('${index + 1}'.padLeft(2, '0'),
            style: TextStyle(color: accent)) :
            SizedBox.square(dimension: 46, child: ClipRRect(
                borderRadius: radius, child: art(track))),
        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Icon(Icons.play_arrow_rounded, color: accent),
      );
    }

    Widget poster(int index, double height) {
      final track = tracks[index];
      return Semantics(button: true, child: GestureDetector(
        onTap: () => openTrack(index),
        child: ClipRRect(borderRadius: radius, child: Stack(children: [
          Positioned.fill(child: art(track)),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x12000000), Color(0xF0000000)]),
          ))),
          ConstrainedBox(constraints: BoxConstraints(minHeight: height),
            child: Padding(padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.play_circle_fill, color: Colors.white, size: 38),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: Text(track.title,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800,
                        fontSize: height > 200 ? 30 : 18))),
                  Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white)),
                ]))),
        ])),
      ));
    }

    Widget metric(String label, int count, IconData icon, VoidCallback onTap) => Material(
      color: colors.surfaceContainerHigh, borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: accent),
            const SizedBox(height: 14),
            Text('$count', style: theme.textTheme.headlineMedium),
            Text(label, style: theme.textTheme.bodyMedium),
          ]))),
    );
    final stats = [
      metric(s.playlists, playlists, Icons.queue_music_rounded, () => openTab(1)),
      metric(s.downloadedTracks, downloads, Icons.download_done_rounded, openDownloads),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (layout == HomeLayout.minimal || layout == HomeLayout.compact)
        Text(greetingFor(DateTime.now(), s), style: theme.textTheme.titleLarge)
      else
        const HomeHeader(),
      const SizedBox(height: 16),
      if (layout == HomeLayout.dashboard) ...[
        if (large) ...[stats.first, const SizedBox(height: 8), stats.last]
        else Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: stats.first), const SizedBox(width: 12), Expanded(child: stats.last),
        ]),
        const SizedBox(height: 16),
      ],
      if (tracks.isEmpty)
        OutlinedButton.icon(onPressed: () => openTab(3),
          icon: const Icon(Icons.search), label: Text(s.search))
      else ...[
        Text(s.recentlyPlayed, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        if (layout == HomeLayout.immersive)
          poster(0, 350)
        else if (layout == HomeLayout.editorial) ...[
          poster(0, 224),
          for (var i = 1; i < tracks.length && i < 3; i++) tile(i),
        ] else if (layout == HomeLayout.bento) ...[
          poster(0, 174),
          const SizedBox(height: 10),
          if (tracks.length >= 3 && !large)
            Row(children: [Expanded(child: poster(1, 158)), const SizedBox(width: 10),
              Expanded(child: poster(2, 158))])
          else
            for (var i = 1; i < tracks.length && i < 3; i++) tile(i),
        ] else
          for (var i = 0; i < tracks.length && i < (layout == HomeLayout.compact ? 4 : 2); i++)
            tile(i, minimal: layout == HomeLayout.minimal),
        if (tracks.length > 1 && layout == HomeLayout.immersive)
          TextButton.icon(onPressed: () => openTrack(1),
              icon: const Icon(Icons.skip_next_rounded),
              label: Text('${ar ? 'التالي' : 'Next'} · ${tracks[1].title}',
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    ]);
  }
}
