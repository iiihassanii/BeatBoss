import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/downloaded_playlist.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/local_library_service.dart';
import '../../core/utils/platform_helper.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../shared/track_list_tile.dart';
import '../shared/batch_download_dialog.dart';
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

  static void openPlaylist(BuildContext context, DownloadedPlaylist playlist) {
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
    final requested = playlist;
    final playlists = settings.getDownloadedPlaylists();
    final selected = requested == null
        ? null
        : playlists.firstWhere(
            (entry) => entry.id == requested.id,
            orElse: () => DownloadedPlaylist(id: requested.id, name: requested.name),
          );
    final individual = settings.individualDownloadIds;
    final arabic = s.code == 'ar' ||
        Localizations.localeOf(context).languageCode == 'ar';
    String availability(int available, int total) => arabic
        ? 'متاح بدون إنترنت $available من $total'
        : '$available of $total available offline';
    final shelf = OfflineShelf(
      all,
      selected == null ? playlists : const [],
      individual: individual,
    );
    final groups = shelf.groups;
    final allForView = selected == null ? all : shelf.orderedTracks(selected);
    final loose = selected == null ? shelf.singles : allForView;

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
                                  if (selected != null &&
                                      allForView.length < selected.trackIds.length)
                                    availability(allForView.length, selected.trackIds.length)
                                  else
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
                if (selected != null &&
                    allForView.length < selected.trackIds.length)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () => _retryMissing(context, selected, arabic),
                        label: Text(arabic
                            ? 'إعادة محاولة تنزيل الأغاني الناقصة'
                            : 'Retry missing downloads'),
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
                        final songs = shelf.orderedTracks(group);
                        final row = ListTile(
                          leading: Icon(Icons.playlist_play_rounded,
                              color: scheme.primary, size: 27),
                          title: Text(group.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(songs.length < group.trackIds.length
                              ? availability(songs.length, group.trackIds.length)
                              : s.nSongs(songs.length)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => openPlaylist(context, group),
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
                  if (loose.isNotEmpty)
                    _SectionHeading(arabic ? 'الأغاني' : 'Songs'),
                ],
                SliverList.builder(
                  itemCount: loose.length,
                  itemBuilder: (context, index) {
                    final track = loose[index];
                    final tile = TrackListTile(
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
                          .removeOfflineEntry(track.id, collectionId: selected?.id),
                    );
                    final kept = individual.contains(track.id);
                    return reveal(
                      ('track', track.id),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        child: selected == null
                            ? tile
                            : Row(
                                children: [
                                  Expanded(child: tile),
                                  IconButton(
                                    isSelected: kept,
                                    icon: const Icon(Icons.bookmark_add_outlined),
                                    selectedIcon: Icon(Icons.bookmark_rounded,
                                        color: scheme.primary),
                                    tooltip: kept
                                        ? (arabic
                                            ? 'إزالة من الأغاني المنفردة فقط'
                                            : 'Remove from individual downloads only')
                                        : (arabic
                                            ? 'احتفظ بها كأغنية منفردة أيضاً'
                                            : 'Also keep as an individual download'),
                                    onPressed: () => _toggleIndividual(
                                        context, settings, track.id, kept, arabic),
                                  ),
                                ],
                              ),
                      ),
                    );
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

  void _retryMissing(
      BuildContext context, DownloadedPlaylist selected, bool arabic) {
    final settings = context.read<SettingsService>();
    final downloads = context.read<DownloadManagerService>();
    final paths = settings.getDownloadedTracks();
    final missing = selected.trackIds.toSet()
      ..removeWhere((id) {
        final path = paths[id];
        return path != null && PlatformHelper.fileExists(path);
      });
    // Snapshots contain IDs only. Never send an unknown ID to the active
    // provider or reuse a stale stream URL from the download registry.
    final sources = <String, Track>{};
    void collect(Iterable<Track> tracks) {
      for (final track in tracks) {
        if (missing.contains(track.id) &&
            track.id.isNotEmpty &&
            (track.addonId?.trim().isNotEmpty ?? false) &&
            track.title.trim().isNotEmpty &&
            track.artist.trim().isNotEmpty &&
            !downloads.isDownloading(track.id)) {
          sources[track.id] = track;
        }
      }
    }

    collect(settings.getDownloadedTracksList());
    if (selected.id.startsWith('local:')) {
      final library = context.read<LocalLibraryService?>();
      try {
        collect(library?.getLibraryTracks(selected.id.substring(6)) ?? const []);
      } catch (_) {
        // A malformed local library need not block registered downloads.
      }
    }
    if (sources.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(arabic
            ? 'لا توجد أغنية جاهزة لإعادة المحاولة. راجع المجموعة الأصلية أو التنزيلات الجارية.'
            : 'No tracks ready to retry. Check the original collection or active downloads.'),
      ));
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BatchDownloadDialog(
        tracks: [
          for (final id in missing)
            if (sources[id] case final track?) track,
        ],
        playlist: selected,
        retryExisting: true,
        unavailableCount: missing.length - sources.length,
      ),
    );
  }

  // Changing this preference must never delete or re-download the file.
  Future<void> _toggleIndividual(BuildContext context, SettingsService settings,
      String id, bool kept, bool arabic) async {
    final messenger = ScaffoldMessenger.of(context);
    String feedback;
    try {
      if (kept) {
        if (!await settings.detachSharedDownload(id)) return;
        feedback = arabic
            ? 'تظل الأغنية متاحة ضمن المجموعة'
            : 'Still available in the collection';
      } else {
        await settings.markIndividualDownload(id);
        if (!settings.individualDownloadIds.contains(id)) return;
        feedback = arabic
            ? 'تم حفظها أيضاً ضمن الأغاني المنفردة'
            : 'Also saved in Songs';
      }
    } catch (_) {
      feedback = arabic
          ? 'تعذر تحديث التنزيلات'
          : 'Could not update downloads';
    }
    if (!context.mounted || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(feedback)));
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
