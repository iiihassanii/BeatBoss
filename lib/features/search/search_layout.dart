import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/services/addon_service.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/local_library_service.dart';
import '../shared/track_list_tile.dart';
import '../shared/track_menu.dart';
import '../shared/universal_image.dart';

enum SearchLayout {
  classic('Classic Search', 'البحث الكلاسيكي'),
  minimal('Minimal', 'مبسّط'),
  grid('Explore Grid', 'شبكة الاستكشاف'),
  editorial('Editorial', 'مجلة');

  const SearchLayout(this.label, this.ar);
  final String label;
  final String ar;

  static SearchLayout from(String id) =>
      values.firstWhere((item) => item.name == id, orElse: () => classic);
}

Future<SearchLayout?> pickSearchLayout(
  BuildContext context,
  SearchLayout initial,
  List<Track> results, {
  required bool wideClassic,
}) {
  final arabic = Localizations.localeOf(context).languageCode == 'ar';
  var selected = initial;
  final demo = results.isEmpty;
  final tracks = demo
      ? [
          Track(id: 'preview-1', title: arabic ? 'قبل الفجر' : 'Before Dawn', artist: 'Noura'),
          Track(id: 'preview-2', title: arabic ? 'مدار' : 'Orbit', artist: 'Sam'),
          Track(id: 'preview-3', title: arabic ? 'نسيم' : 'Breeze', artist: 'Lina'),
          Track(id: 'preview-4', title: arabic ? 'ألوان' : 'Colours', artist: 'Noor'),
        ]
      : results.take(6).toList();
  return showModalBottomSheet<SearchLayout>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => StatefulBuilder(
      builder: (context, update) => FractionallySizedBox(
        heightFactor: .78,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  arabic
                      ? (demo ? 'معاينة النتائج • مثال' : 'معاينة النتائج')
                      : (demo ? 'Result preview • Sample songs' : 'Result preview'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    for (final item in SearchLayout.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(arabic ? item.ar : item.label),
                          selected: selected == item,
                          onSelected: (_) => update(() => selected = item),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: ExcludeFocus(child: CustomScrollView(
                    key: ValueKey(selected),
                    slivers: [
                      SliverIgnorePointer(
                        sliver: SearchTrackSliver(
                          layout: selected,
                          tracks: tracks,
                          count: tracks.length,
                          wideClassic: wideClassic,
                        ),
                      ),
                    ],
                  )),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheet, selected),
                    child: Text(arabic ? 'تطبيق على هذا الثيم' : 'Apply to this theme'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shared by live results and the read-only layout picker. Keep the original
/// list and indices for playback, even when a section only shows a few rows.
class SearchTrackSliver extends StatelessWidget {
  const SearchTrackSliver({
    super.key,
    required this.layout,
    required this.tracks,
    required this.count,
    this.start = 0,
    this.wideClassic = false,
  });

  final SearchLayout layout;
  final List<Track> tracks;
  final int count;
  final int start;
  final bool wideClassic;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(builder: (context, constraints) {
      final width = constraints.crossAxisExtent;
      final columns = switch (layout) {
        SearchLayout.grid => (width / 136).floor().clamp(1, 6).toInt(),
        SearchLayout.classic when wideClassic && width >= 720 => 2,
        _ => 1,
      };
      return SliverList.builder(
        itemCount: (count / columns).ceil(),
        itemBuilder: (context, row) => Padding(
          padding: EdgeInsets.only(bottom: columns > 1 ? 12 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int col = 0; col < columns; col++) ...[
                if (col > 0) const SizedBox(width: 12),
                Expanded(
                  child: row * columns + col < count
                      ? _item(context, start + row * columns + col)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _item(BuildContext context, int index) {
    final track = tracks[index];
    if (layout == SearchLayout.classic ||
        (layout == SearchLayout.editorial && index != 0)) {
      return TrackListTile(
        track: track,
        tracks: tracks,
        index: index,
        showInfoText: true,
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final feature = layout == SearchLayout.editorial;
    final minimal = layout == SearchLayout.minimal;
    final cover = track.albumCover;
    final radius = BorderRadius.circular(feature ? 22 : 14);
    final strings = AppStrings.of(context);
    final active = context.select<AudioPlayerService, bool>((player) =>
        player.currentTrack?.id == track.id &&
        player.currentTrack?.addonId == track.addonId &&
        player.isPlaying);
    return Padding(
      padding: EdgeInsets.only(bottom: feature ? 16 : 0),
      child: Material(
        color: feature ? scheme.surfaceContainerHigh : Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            final player = context.read<AudioPlayerService>();
            if (player.currentTrack?.id == track.id &&
                player.currentTrack?.addonId == track.addonId) {
              player.togglePlayPause();
            } else {
              player.playAll(tracks, startIndex: index);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!minimal)
                AspectRatio(
                  aspectRatio: feature ? 1.85 : 1,
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(fit: StackFit.expand, children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [scheme.primaryContainer, scheme.tertiaryContainer],
                          ),
                        ),
                        child: Icon(Icons.album_outlined, size: 54, color: scheme.onPrimaryContainer),
                      ),
                      if (cover != null && cover.isNotEmpty)
                        LayoutBuilder(
                          builder: (context, box) => AppArtworkImage(
                            imageUrl: cover,
                            fit: BoxFit.cover,
                            memCacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
                            errorWidget: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                      PositionedDirectional(
                        end: 10,
                        bottom: 10,
                        child: CircleAvatar(
                          backgroundColor: scheme.primary,
                          foregroundColor: scheme.onPrimary,
                          child: Icon(active ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        ),
                      ),
                    ]),
                  ),
                ),
              Padding(
                padding: EdgeInsetsDirectional.only(start: feature ? 14 : 0, top: 6, bottom: 6),
                child: Row(children: [
                  if (minimal)
                    SizedBox(
                      width: 36,
                      child: active
                          ? Icon(Icons.graphic_eq, color: scheme.primary)
                          : Text((index + 1).toString().padLeft(2, '0'),
                              style: theme.textTheme.labelMedium),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track.title,
                            maxLines: feature ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: (feature ? theme.textTheme.titleLarge : theme.textTheme.titleSmall)
                                ?.copyWith(fontWeight: FontWeight.w700,
                                    color: active ? scheme.primary : scheme.onSurface)),
                        Text(track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (minimal) _TrackLike(track: track),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'favourite',
                        child: Text(context.read<LocalLibraryService>().isFavourite(track.id)
                            ? strings.unlikeRemove : strings.likeTrack),
                      ),
                      ...trackMenuItems(
                        strings: strings,
                        includeDownload: _canDownload(context, track) &&
                            !context.read<DownloadManagerService>().isDownloaded(track.id) &&
                            !context.read<DownloadManagerService>().isDownloading(track.id),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'favourite') {
                        context.read<LocalLibraryService>().toggleFavourite(track);
                      } else {
                        handleTrackMenuAction(context, track, value);
                      }
                    },
                  ),
                ]),
              ),
              if (!minimal) _ResultActions(track: track),
              if (minimal) const Divider(height: 1),
            ],
          ),
        ),
      ),
    );
  }
}

bool _canDownload(BuildContext context, Track track) {
  if (kIsWeb || track.id.isEmpty ||
      context.read<SettingsService>().isDownloaded(track.id)) return false;
  final source = track.addonId;
  if (source != null && source.isNotEmpty) {
    final addons = context.read<AddonService>();
    if (!addons.isAddonEnabled(source) ||
        !addons.installedAddons.any((a) => a.id == source)) return false;
  }
  final url = track.streamURL?.trim() ?? '';
  if (url.isEmpty) return source != null && source.isNotEmpty;
  final uri = Uri.tryParse(url);
  return uri != null && uri.host.isNotEmpty &&
      (uri.scheme == 'https' || uri.scheme == 'http');
}

class _TrackLike extends StatelessWidget {
  const _TrackLike({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final liked = context.select<LocalLibraryService, bool>(
        (library) => library.isFavourite(track.id));
    return IconButton(
      tooltip: liked ? s.unlikeRemove : s.likeTrack,
      isSelected: liked,
      icon: const Icon(Icons.favorite_border_rounded),
      selectedIcon: Icon(Icons.favorite_rounded,
          color: Theme.of(context).colorScheme.primary),
      onPressed: () => context.read<LocalLibraryService>().toggleFavourite(track),
    );
  }
}

class _ResultActions extends StatelessWidget {
  const _ResultActions({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final saved = context.select<DownloadManagerService, bool>(
        (d) => d.isDownloaded(track.id));
    final busy = context.select<DownloadManagerService, bool>(
        (d) => d.isDownloading(track.id));
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(alignment: WrapAlignment.spaceEvenly, children: [
          _TrackLike(track: track),
          IconButton(
            tooltip: s.playNext,
            icon: const Icon(Icons.playlist_play_rounded),
            onPressed: () => handleTrackMenuAction(context, track, TrackMenuAction.playNext),
          ),
          IconButton(
            tooltip: s.addToQueue,
            icon: const Icon(Icons.add_to_queue_rounded),
            onPressed: () => handleTrackMenuAction(context, track, TrackMenuAction.addQueue),
          ),
          if (saved || busy)
            SizedBox.square(
              dimension: 48,
              child: Center(child: Icon(
                saved ? Icons.download_done_rounded : Icons.downloading_rounded,
                semanticLabel: saved ? s.downloadedLabel :
                    (ar ? 'جارٍ التنزيل' : 'Downloading'),
              )),
            )
          else if (_canDownload(context, track))
            IconButton(
              tooltip: s.downloadLabel,
              icon: const Icon(Icons.download_rounded),
              onPressed: () {
                if (_canDownload(context, track)) {
                  downloadTrackWithFeedback(context, track);
                }
              },
            ),
        ]),
      ),
    );
  }
}
