import '../../../core/models/offline_layout.dart';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/downloaded_playlist.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/utils/platform_helper.dart';
import '../../library/library_screen.dart';
import '../../downloads/downloads_screen.dart';
import '../../shared/media_card.dart';
import '../../shared/mix_card.dart';
import '../../shared/shelf_section.dart';

/// The saved local playlists, using the same cards as Made for You. This is
/// independent of recommendation accounts and never copies or syncs a playlist.
class HomePlaylistsSection extends StatelessWidget {
  const HomePlaylistsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final libraries = context.watch<LocalLibraryService>().getLibraries();
    if (libraries.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: ShelfSection(
        title: AppStrings.of(context).playlists,
        height: 215,
        itemWidth: MixCard.width,
        children: [
          for (final playlist in libraries)
            _PlaylistCard(
                key: ValueKey('home-playlist-${playlist.id}'),
                playlist: playlist),
        ],
      ),
    );
  }
}

// ShelfSection reads children by index in its ListView.separated builder.
// Avoid allocating every card and tap callback when a library is large.
class _OfflineCards extends ListBase<Widget> {
  _OfflineCards(this._count, this._build);

  final int _count;
  final Widget Function(int index) _build;

  @override
  int get length => _count;

  @override
  Widget operator [](int index) => _build(index);

  @override
  void operator []=(int index, Widget value) =>
      throw UnsupportedError('Offline cards are read-only');

  @override
  set length(int value) => throw UnsupportedError('Offline cards are read-only');
}

class HomeOfflineSection extends StatelessWidget {
  const HomeOfflineSection({super.key, this.preview, this.previewSmall});
  final bool? previewSmall;
  final OfflineLayout? preview;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final layout = preview ?? settings.offlineLayout;
    if (layout == OfflineLayout.hidden) return const SizedBox.shrink();
    final available = preview == null ? settings.getAvailableDownloadedTracks() : <Track>[];
    final s = AppStrings.of(context);
    final heading = Localizations.localeOf(context).languageCode == 'ar'
        ? 'بدون إنترنت'
        : 'offline';
    final sample = preview != null;
    final shelf = sample
        ? OfflineShelf([
            Track(id: 'group', title: 'After dusk', artist: 'Demo'),
            Track(id: 'single', title: 'First light', artist: 'Demo'),
          ], const [
            DownloadedPlaylist(id: 'collection', name: 'Evening drive',
                trackIds: ['group']),
          ], individual: const {'single'})
        : OfflineShelf(available, settings.getDownloadedPlaylists(),
            individual: settings.individualDownloadIds);
    final groups = layout != OfflineLayout.songsOnly && shelf.groups.isNotEmpty;
    final singles = layout != OfflineLayout.groupsOnly && shelf.singles.isNotEmpty;
    if (!groups && !singles) {
      if (available.isNotEmpty) return const SizedBox.shrink();
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.only(top: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(AppStrings.of(context).noDownloadsYet,
                style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      );
    }
    final tracks = shelf.singles;
    // Keep the square cover and gap fixed. Scale only the space reserved
    // for MediaCard's two caption lines, including their line spacing.
    const captionHeight = 205.0 - MediaCard.width - 8.0;
    final scaler = MediaQuery.textScalerOf(context);
    final captionScale = (scaler.scale(13) + scaler.scale(12)) / 25;
    final width = (previewSmall ?? settings.smallOfflineCards) ? 112.0 : MediaCard.width;
    final shelfHeight = width + 55.0 +
        captionHeight * (captionScale > 1.0 ? captionScale - 1.0 : 0.0);
    final collections = Padding(
            padding: const EdgeInsets.only(top: 26),
            child: ShelfSection(
              title: heading,
              preserveTitleCase: true,
              subtitle: s.playlists,
              onSeeAll: () => DownloadsScreen.openAll(context),
              height: shelfHeight,
              itemWidth: width,
              children: _OfflineCards(shelf.groups.length, (i) {
                final group = shelf.groups[i];
                final songs = shelf.orderedTracks(group);
                return MediaCard(
                  cardWidth: width,
                  key: ValueKey('offline-group-${group.id}'),
                  title: group.name,
                  subtitle: s.nSongs(songs.length),
                  imageUrl: songs.first.displayImage,
                  onTap: () => DownloadsScreen.openPlaylist(context, group),
                );
              }),
            ),
          );
    final songs = Padding(
            padding: const EdgeInsets.only(top: 26),
            child: ShelfSection(
              title: !groups ? heading : s.downloadedTracks,
              preserveTitleCase: true,
              subtitle: !groups ? s.downloadedTracks : null,
              onSeeAll: () => DownloadsScreen.openAll(context),
              height: shelfHeight,
              itemWidth: width,
              children: _OfflineCards(tracks.length, (i) {
                final track = tracks[i];
                return MediaCard(
                  cardWidth: width,
                  key: ValueKey('offline-track-${track.id}'),
                  title: track.title,
                  subtitle: track.artist,
                  imageUrl: track.displayImage,
                  onTap: () => context
                      .read<AudioPlayerService>()
                      .playAll(tracks, startIndex: i),
                );
              }),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups && layout != OfflineLayout.songsFirst) collections,
        if (singles) songs,
        if (groups && layout == OfflineLayout.songsFirst) collections,
      ],
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({super.key, required this.playlist});
  final MusicLibrary playlist;

  @override
  Widget build(BuildContext context) {
    final local = context.read<LocalLibraryService>();
    final covers = local.getLibraryCovers(playlist.id);
    final custom = local.getLibraryArtwork(playlist.id);
    final art =
        custom != null && custom.isNotEmpty && PlatformHelper.fileExists(custom)
            ? PlatformHelper.buildLocalFileImage(
                custom,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Center(
                      child: Icon(Icons.queue_music_rounded, size: 50)),
                ),
              )
            : null;
    final strings = AppStrings.of(context);
    final count = playlist.trackCount ?? 0;
    return MixCard(
      title: playlist.name,
      subtitle: strings.nSongs(count),
      artwork: art,
      covers: covers,
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => LibraryScreen(openLocalPlaylistId: playlist.id),
      )),
      onPlay: count == 0
          ? null
          : () {
              final tracks = local.getLibraryTracks(playlist.id);
              if (tracks.isNotEmpty)
                context.read<AudioPlayerService>().playAll(tracks);
            },
    );
  }
}
