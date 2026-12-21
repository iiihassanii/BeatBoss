import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/downloaded_playlist.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../shared/track_list_tile.dart';
import '../shared/beatboss_motion.dart';

/// Downloaded playlist groups and individually downloaded tracks.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key, this.playlist});

  final DownloadedPlaylist? playlist;

  static void openAll(BuildContext context) {
    final s = AppStrings.of(context);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(s.downloads)),
        body: const DownloadsScreen(),
      ),
    ));
  }

  void _openPlaylist(BuildContext context, DownloadedPlaylist playlist) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(playlist.name)),
        body: DownloadsScreen(playlist: playlist),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final liquid = settings.uiStyle == AppUiStyle.liquid;
    final all = settings.getAvailableDownloadedTracks();
    final byId = {for (final track in all) track.id: track};
    List<Track> orderedTracks(DownloadedPlaylist group) => [
          for (final id in group.trackIds)
            if (byId[id] case final track?) track,
        ];
    final selected = playlist;
    final groups = selected == null
        ? [
            for (final group in settings.getDownloadedPlaylists())
              if (group.trackIds.any(byId.containsKey)) group,
          ]
        : const <DownloadedPlaylist>[];
    final groupedIds = <String>{for (final group in groups) ...group.trackIds};
    final allForView = selected == null ? all : orderedTracks(selected);
    final loose = selected != null
        ? allForView
        : all.where((track) => !groupedIds.contains(track.id)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: FirstOpenListMotion(
        ids: [
          for (final group in groups) ('playlist', group.id),
          for (final track in loose) ('track', track.id)
        ],
        builder: (context, reveal) => SilkyScroll(
          builder: (context, controller, physics, _) => CustomScrollView(
            controller: controller,
            physics: physics,
            slivers: [
              if (allForView.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: FutureBuilder<int>(
                            future: selected == null
                                ? settings.getStorageSize()
                                : null,
                            builder: (context, snapshot) {
                              final size = snapshot.data;
                              return Text(
                                [
                                  s.nSongs(allForView.length),
                                  if (size != null)
                                    '${(size / (1024 * 1024)).toStringAsFixed(1)} MB',
                                ].join(' · '),
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant),
                              );
                            },
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => context
                              .read<AudioPlayerService>()
                              .playAll(allForView),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(s.playAll),
                        ),
                      ],
                    ),
                  ),
                ),
                if (groups.isNotEmpty) ...[
                  _SectionHeading(s.playlists),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 5),
                    sliver: SliverList.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        final songs = orderedTracks(group);
                        final row = ListTile(
                          leading: Icon(Icons.playlist_play_rounded,
                              color: scheme.primary, size: 27),
                          title: Text(group.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(s.nSongs(songs.length)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _openPlaylist(context, group),
                        );
                        return reveal(
                            ('playlist', group.id),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: liquid
                                  ? LiquidGlassTheme.glassSurface(child: row)
                                  : Card(margin: EdgeInsets.zero, child: row),
                            ));
                      },
                    ),
                  ),
                  if (loose.isNotEmpty) const _SectionHeading('Songs'),
                ],
                SliverList.builder(
                  itemCount: loose.length,
                  itemBuilder: (context, index) {
                    final track = loose[index];
                    return reveal(
                        ('track', track.id),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
                          child: TrackListTile(
                            key: ValueKey(track.id),
                            track: track,
                            tracks: loose,
                            index: index,
                            onPlay: () => context
                                .read<AudioPlayerService>()
                                .playAll(loose, startIndex: index),
                            removeLabel: s.deleteDownload,
                            onRemove: () => context
                                .read<DownloadManagerService>()
                                .deleteDownload(track.id),
                          ),
                        ));
                  },
                ),
                if (selected == null)
                  const SliverToBoxAdapter(child: SizedBox(height: 150)),
              ] else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded,
                            size: 58, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text(s.noDownloadsYet,
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 9),
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
      );
}
