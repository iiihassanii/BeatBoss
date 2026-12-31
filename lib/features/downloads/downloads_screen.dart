import '../shared/universal_image.dart';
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
import '../shared/continuity/player_surface.dart';

/// Downloaded playlist groups and individually downloaded tracks.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key, this.playlist, this.initialQuery = ''});

  final String initialQuery;

  final DownloadedPlaylist? playlist;

  static void openAll(BuildContext context) {
    final s = AppStrings.of(context);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(s.downloads)),
        body: const DownloadsScreen(),
        bottomNavigationBar: persistentPlayerBar,
      ),
    ));
  }

  static void openPlaylist(BuildContext context, DownloadedPlaylist playlist,
      {String initialQuery = ''}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(playlist.name)),
        body: DownloadsScreen(playlist: playlist, initialQuery: initialQuery),
        bottomNavigationBar: persistentPlayerBar,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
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
    final shelf = OfflineShelf(
      all,
      selected == null ? playlists : const [],
      individual: individual,
    );
    return _DownloadBrowser(
      key: ValueKey(requested?.id),
      initialQuery: initialQuery,
      shelf: shelf,
      all: selected == null ? all : shelf.orderedTracks(selected),
      selected: selected,
      individual: individual,
      storage: selected == null && all.isNotEmpty ? settings.getStorageSize() : null,
    );
  }
}

enum _Scope { all, complete, partial, singles }

String _normalize(String text) => text.toLowerCase()
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll('ى', 'ي')
    .trim();

/// Keep disk access above this widget. Typing only filters a verified shelf.
class _DownloadBrowser extends StatefulWidget {
  const _DownloadBrowser({
    super.key, required this.initialQuery, required this.shelf, required this.all,
    required this.selected, required this.individual, required this.storage,
  });
  final String initialQuery;
  final OfflineShelf shelf;
  final List<Track> all;
  final DownloadedPlaylist? selected;
  final Set<String> individual;
  final Future<int>? storage;

  @override
  State<_DownloadBrowser> createState() => _DownloadBrowserState();
}

class _DownloadBrowserState extends State<_DownloadBrowser> {
  late final TextEditingController _query =
      TextEditingController(text: widget.initialQuery);
  _Scope _scope = _Scope.all;
  String? _draft;
  AppUiStyle? _draftStyle;
  bool _saving = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsService>();
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final liquid = settings.uiStyle == AppUiStyle.liquid;
    final shelf = widget.shelf;
    final selected = widget.selected;
    final individual = widget.individual;
    final allForView = widget.all;
    final arabic = s.code == 'ar' ||
        Localizations.localeOf(context).languageCode == 'ar';
    String availability(int available, int total) => arabic
        ? 'متاح بدون إنترنت $available من $total'
        : '$available of $total available offline';
    final style = settings.uiStyle;
    final editing = _draft != null && _draftStyle == style;
    final view = selected != null ? 'classic' :
        editing ? _draft! : settings.downloadView;
    final grid = view == 'grid';
    final manager = view == 'manager';
    final titles = {
      'classic': arabic ? 'كلاسيكي' : 'Classic',
      'grid': arabic ? 'شبكة الأغلفة' : 'Artwork grid',
      'manager': arabic ? 'مدير التنزيلات' : 'Download manager',
      'storage': arabic ? 'مساحة التخزين' : 'Storage dashboard',
    };
    Widget entries(int count, IndexedWidgetBuilder builder) {
      if (!grid) return SliverList.builder(itemCount: count, itemBuilder: builder);
      return SliverLayoutBuilder(builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final columns = (box.crossAxisExtent / (145 * scale.clamp(1.0, 1.8)))
            .floor().clamp(1, 6).toInt();
        return SliverGrid.builder(
          itemCount: count, itemBuilder: builder,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12,
            mainAxisExtent: box.crossAxisExtent / columns + 28 + 48 * scale,
          ),
        );
      });
    }
    final query = _normalize(_query.text);
    final terms = query.split(RegExp(r'\s+'));
    bool matches(String text) {
      if (query.isEmpty) return true;
      final value = _normalize(text);
      return terms.every(value.contains);
    }

    final matched = <String>{
      for (final track in allForView)
        if (matches('${track.title} ${track.artist} ${track.albumTitle ?? ''}'))
          track.id,
    };
    final groups = <DownloadedPlaylist>[];
    final visible = <String>{};
    final named = <String>{};
    if (_scope != _Scope.singles) {
      for (final group in shelf.groups) {
        final songs = shelf.orderedTracks(group);
        final partial = songs.length < group.trackIds.length;
        if ((_scope == _Scope.complete && partial) ||
            (_scope == _Scope.partial && !partial)) continue;
        final byName = matches(group.name);
        if (!byName && !songs.any((track) => matched.contains(track.id))) continue;
        groups.add(group);
        if (byName) named.add(group.id);
        for (final track in songs) {
          if (byName || matched.contains(track.id)) visible.add(track.id);
        }
      }
    }
    final loose = [
      if (_scope == _Scope.all || _scope == _Scope.singles)
        for (final track in selected == null ? shelf.singles : allForView)
          if (matched.contains(track.id)) track,
    ];
    visible.addAll(loose.map((track) => track.id));
    final filtering = query.isNotEmpty || _scope != _Scope.all;
    final playable = filtering
        ? allForView.where((track) => visible.contains(track.id)).toList()
        : allForView;
    final clear = arabic ? 'مسح البحث والفلاتر' : 'Clear search and filters';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: FirstOpenListMotion(
        ids: [
          for (final group in groups) ('playlist', group.id),
          for (final track in loose) ('track', track.id)
        ],
        builder: (context, reveal) => SilkyScroll(
          builder: (context, controller, physics, _) => CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            controller: controller,
            physics: physics,
            slivers: [
              if (selected == null)
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, children: [
                      for (final entry in titles.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: view == entry.key,
                          onSelected: _saving ? null : (_) => setState(() {
                            _draftStyle = style;
                            _draft = entry.key == settings.downloadView ? null : entry.key;
                          }),
                        ),
                    ]),
                    if (editing) ...[
                      Text(arabic ? 'معاينة أدناه لهذا الثيم' : 'Preview below for this theme'),
                      Wrap(spacing: 10, children: [
                        TextButton(
                          onPressed: _saving ? null : () => setState(() => _draft = null),
                          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                        ),
                        FilledButton(
                          onPressed: _saving ? null : () async {
                            if (settings.uiStyle != style) return;
                            setState(() => _saving = true);
                            try {
                              await settings.setDownloadView(view);
                              if (mounted) setState(() => _draft = null);
                            } catch (_) {
                              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(arabic ? 'تعذّر حفظ العرض' : 'Could not save layout')));
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                          child: Text(arabic ? 'تطبيق' : 'Apply'),
                        ),
                      ]),
                    ],
                  ]),
                )),
              if (manager) SliverToBoxAdapter(child: _Transfers(arabic)),
              if (view == 'storage')
                SliverToBoxAdapter(child: _StorageDashboard(widget, arabic)),
              if (allForView.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      TextField(
                        controller: _query,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          labelText: selected == null
                              ? (arabic ? 'البحث في التنزيلات' : 'Search downloads')
                              : (arabic ? 'البحث في المجموعة' : 'Search collection'),
                          suffixIcon: _query.text.isEmpty ? null : IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                            onPressed: () => setState(_query.clear),
                          ),
                        ),
                      ),
                      if (selected == null) ...[
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, children: [
                          for (final entry in [
                            (_Scope.all, arabic ? 'الكل' : 'All'),
                            (_Scope.complete, arabic ? 'مجموعات مكتملة' : 'Complete collections'),
                            (_Scope.partial, arabic ? 'مجموعات ناقصة' : 'Partial collections'),
                            (_Scope.singles, arabic ? 'أغانٍ منفردة' : 'Individual songs'),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: _scope == entry.$1,
                              onSelected: (_) => setState(() => _scope = entry.$1),
                            ),
                        ]),
                      ],
                    ]),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: FutureBuilder<int>(
                            future: widget.storage,
                            builder: (context, snapshot) {
                              final size = snapshot.data;
                              return Text(
                                [
                                  if (filtering)
                                    s.nSongs(playable.length)
                                  else if (selected != null &&
                                      allForView.length < selected.trackIds.length)
                                    availability(allForView.length, selected.trackIds.length)
                                  else
                                    s.nSongs(allForView.length),
                                  if (size != null && !filtering && view != 'storage')
                                    '${(size / (1024 * 1024)).toStringAsFixed(1)} MiB',
                                ].join(' · '),
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant),
                              );
                            },
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: playable.isEmpty ? null : () => context
                              .read<AudioPlayerService>()
                              .playAll(playable),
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
                if (filtering && playable.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        Text(s.noResultsFound),
                        TextButton(
                          onPressed: () => setState(() {
                            _query.clear();
                            _scope = _Scope.all;
                          }),
                          child: Text(clear),
                        ),
                      ]),
                    ),
                  ),
                if (groups.isNotEmpty) ...[
                  _SectionHeading(s.playlists),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 5),
                    sliver: entries(groups.length, (context, index) {
                        final group = groups[index];
                        final songs = shelf.orderedTracks(group);
                        void open() => DownloadsScreen.openPlaylist(context, group,
                            initialQuery: named.contains(group.id) ? '' : _query.text);
                        if (grid && songs.isNotEmpty) {
                          return reveal(('playlist', group.id), _DownloadArtwork(
                            track: songs.first, title: group.name, onTap: open,
                            subtitle: availability(songs.length, group.trackIds.length),
                          ));
                        }
                        final row = ListTile(
                          leading: Icon(Icons.playlist_play_rounded,
                              color: scheme.primary, size: 27),
                          title: Text(group.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(songs.length < group.trackIds.length
                              ? availability(songs.length, group.trackIds.length)
                              : s.nSongs(songs.length)),
                          trailing: manager && songs.length < group.trackIds.length
                              ? IconButton(icon: const Icon(Icons.refresh),
                                  tooltip: arabic ? 'إعادة المحاولة' : 'Retry missing',
                                  onPressed: () => _retryMissing(context, group, arabic))
                              : const Icon(Icons.chevron_right_rounded),
                          onTap: open,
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
                SliverPadding(
                  padding: grid ? const EdgeInsets.symmetric(horizontal: 14) : EdgeInsets.zero,
                  sliver: entries(loose.length, (context, index) {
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
                    if (grid) {
                      return reveal(('track', track.id), _DownloadArtwork(
                        track: track, title: track.title, subtitle: track.artist,
                        onTap: () => context.read<AudioPlayerService>().playAll(loose, startIndex: index),
                        actions: () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (_) => SafeArea(child: SingleChildScrollView(child: tile)),
                        ),
                      ));
                    }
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
                  }),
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

class _DownloadArtwork extends StatelessWidget {
  const _DownloadArtwork({required this.track, required this.title,
    required this.subtitle, required this.onTap, this.actions});
  final Track track;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fallback = ColoredBox(
      color: colors.secondaryContainer,
      child: Center(child: Icon(actions == null ? Icons.album : Icons.music_note,
          size: 44, color: colors.onSecondaryContainer)),
    );
    final image = track.displayImage;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Stack(fit: StackFit.expand, children: [
            if (image.isEmpty) fallback else LayoutBuilder(builder: (context, box) =>
                AppArtworkImage(imageUrl: image, fit: BoxFit.cover,
                  memCacheWidth: artworkCacheWidth(context, box.maxWidth),
                  placeholder: (_, __) => fallback, errorWidget: (_, __, ___) => fallback)),
            if (actions != null)
              PositionedDirectional(top: 4, end: 4, child: IconButton.filledTonal(
                tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                icon: const Icon(Icons.more_horiz),
                onPressed: actions,
              )),
          ])),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Transfers extends StatelessWidget {
  const _Transfers(this.ar);
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final downloads = context.watch<DownloadManagerService?>();
    final active = downloads?.activeDownloads ?? const <String, double>{};
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ar ? 'التنزيلات الجارية · ${active.length}' : 'Active transfers · ${active.length}',
              style: Theme.of(context).textTheme.titleMedium),
          for (final (i, percent) in active.values.indexed) ...[
            const SizedBox(height: 12),
            Text([
              ar ? 'تنزيل ${i + 1}' : 'Transfer ${i + 1}',
              if (percent.isFinite && percent > 0) '${percent.clamp(0, 100).floor()}%',
            ].join(' · ')),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: percent.isFinite && percent > 0
                ? percent.clamp(0, 100) / 100 : null),
          ],
        ],
      )),
    );
  }
}

class _StorageDashboard extends StatelessWidget {
  const _StorageDashboard(this.browser, this.ar);
  final _DownloadBrowser browser;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final shelf = browser.shelf;
    final incomplete = shelf.groups.where((group) =>
        shelf.orderedTracks(group).length < group.trackIds.length).length;
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ar ? 'كل التنزيلات على هذا الجهاز' : 'All downloads on this device'),
          if (browser.storage != null)
            FutureBuilder<int>(
              future: browser.storage,
              builder: (context, state) => Text(state.hasData
                  ? '${(state.data! / (1024 * 1024)).toStringAsFixed(1)} MiB'
                  : state.hasError ? (ar ? 'الحجم غير متاح' : 'Size unavailable') : '…',
                  style: Theme.of(context).textTheme.headlineMedium),
            ),
          const SizedBox(height: 10),
          Wrap(spacing: 14, runSpacing: 8, children: [
            Text(ar ? 'الأغاني · ${browser.all.length}' : 'Tracks · ${browser.all.length}'),
            Text(ar ? 'المجموعات · ${shelf.groups.length}' : 'Collections · ${shelf.groups.length}'),
            Text(ar ? 'الناقصة · $incomplete' : 'Partial · $incomplete'),
          ]),
          if (shelf.groups.isNotEmpty) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (shelf.groups.length - incomplete) / shelf.groups.length,
                semanticsLabel: ar ? 'نسبة المجموعات المكتملة' : 'Complete collections'),
          ],
        ],
      )),
    );
  }
}
