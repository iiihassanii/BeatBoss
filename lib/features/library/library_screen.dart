import 'playlist_selection.dart';
import 'smart_playlists.dart';
import 'library_hub_layout.dart';
import 'playlist_stats.dart';
import '../settings/playlist_header_picker.dart';
import '../shared/collection_hero.dart';
import '../shared/continuity/tab_back_scope.dart';
import '../shared/media_card.dart' show CoverArt;
import 'package:file_picker/file_picker.dart';
import '../shared/beatboss_motion.dart';
import '../../core/utils/platform_helper.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/aurora_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/mornye_theme.dart';
import '../../core/theme/reference_theme.dart';
import 'outline_library_art.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/local_folder_service.dart';
import '../../core/services/local_library_service.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/models/models.dart';
import '../../core/models/downloaded_playlist.dart';
import '../shared/track_list_tile.dart';
import '../shared/batch_download_dialog.dart';
import '../../core/utils/app_toast.dart';
import 'package:silky_scroll/silky_scroll.dart';
import '../favourites/favourites_screen.dart';
import '../downloads/downloads_screen.dart';
import 'listening_stats_screen.dart';
import '../import/playlist_import_dialog.dart';
import '../player/player_bar.dart';
import '../shared/addon_detail_screen.dart';
import '../../core/services/stream_cache_service.dart';
import 'cache_screen.dart';

enum _PlaylistSort {
  original('Playlist order', 'ترتيب القائمة'),
  title('Title', 'العنوان'),
  artist('Artist', 'الفنان'),
  album('Album', 'الألبوم'),
  duration('Duration', 'المدة');

  const _PlaylistSort(this.label, this.arabic);
  final String label, arabic;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.openLocalPlaylistId});

  /// A standalone detail route, such as a playlist opened from Home.
  final String? openLocalPlaylistId;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  // Addon State
  List<MusicLibrary> _addonLibraries = [];
  bool _isLoadingAddon = false;

  // Selected State
  String? _selectedSection;
  LocalFolderEntry? _selectedLocalFolder;
  MusicLibrary? _selectedLibrary;
  List<Track>? _libraryTracks;
  final _playlistQuery = TextEditingController();
  bool _searchingPlaylist = false;
  bool _offlinePlaylist = false;
  final _availability = PlaylistAvailability();

  void _openPlaylistSearch({bool offline = false}) {
    _playlistQuery.clear();
    _availability.clear();
    setState(() {
      _playlistSort = _PlaylistSort.original;
      _offlinePlaylist = offline;
      _searchingPlaylist = true;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Settings notify when downloads change. Reuse file checks between
    // keystrokes, but refresh after changes to the library or settings.
    _availability.clear();
  }

  _PlaylistSort _playlistSort = _PlaylistSort.original;
  bool _isLocalSelected = false;
  bool _reorderingHub = false;
  bool _reorderingPlaylists = false;
  String? _selectedPlaylistFolderId;

  @override
  void initState() {
    super.initState();
    if (widget.openLocalPlaylistId != null) return;
    _loadAddonLibraries();

    // Capture service to avoid context lookup after unmount
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AddonService>().addListener(_onAddonChanged);
      }
    });
  }

  @override
  void dispose() {
    _playlistQuery.dispose();
    // Safely remove listener - if we have access to context here, it's usually okay,
    // but we check mounted to be sure.
    try {
      if (widget.openLocalPlaylistId == null) {
        context.read<AddonService>().removeListener(_onAddonChanged);
      }
    } catch (_) {}
    super.dispose();
  }

  void _onAddonChanged() {
    if (mounted) {
      _loadAddonLibraries();
    }
  }

  Future<void> _loadAddonLibraries() async {
    if (!mounted) return;

    final addonService = context.read<AddonService>();
    if (!addonService.supportsLibrary) {
      if (mounted) {
        setState(() {
          _addonLibraries = [];
          if (!_isLocalSelected && _selectedLibrary != null) {
            _selectedLibrary = null;
          }
        });
      }
      return;
    }

    if (mounted) setState(() => _isLoadingAddon = true);
    final libs = await addonService.getLibraries();

    if (!mounted) return;

    // Sort: Favourites to the top
    libs.sort((a, b) {
      bool aIsSys = addonService.isSystemLibrary(a.name);
      bool bIsSys = addonService.isSystemLibrary(b.name);
      if (aIsSys && !bIsSys) return -1;
      if (!aIsSys && bIsSys) return 1;
      return a.name.compareTo(b.name);
    });

    setState(() {
      _addonLibraries = libs;
      _isLoadingAddon = false;
    });
  }

  Future<void> _loadLibraryTracks(MusicLibrary library, bool isLocal) async {
    setState(() {
      _searchingPlaylist = false;
      _selectedLibrary = library;
      _isLocalSelected = isLocal;
      _libraryTracks = null;
    });

    List<Track> tracks = [];
    if (isLocal) {
      final localService = context.read<LocalLibraryService>();
      tracks = localService.getLibraryTracks(library.id);
    } else {
      final addonService = context.read<AddonService>();
      tracks = await addonService.getLibraryTracks(library.id, limit: 1000);
    }

    if (mounted) {
      setState(() => _libraryTracks = tracks);
    }
  }

  void _openSection(String section) {
    setState(() {
      _selectedSection = section;
      _selectedLocalFolder = null;
      _selectedPlaylistFolderId = null;
      _selectedLibrary = null;
      _libraryTracks = null;
      _reorderingPlaylists = false;
    });
  }

  void _openPlaylistFolder(String folderId) {
    setState(() {
      _selectedPlaylistFolderId = folderId;
      _reorderingPlaylists = false;
    });
  }

  void _openLocalFolder(LocalFolderEntry folder) {
    setState(() {
      _selectedLocalFolder = folder;
    });
  }

  void _goBack() {
    if (!mounted) return;
    if (_searchingPlaylist) {
      setState(() => _searchingPlaylist = false);
      return;
    }
    if (_selectedLibrary != null) {
      final wasAddon = !_isLocalSelected;
      setState(() {
        _selectedLibrary = null;
        _libraryTracks = null;
      });
      if (wasAddon) {
        _loadAddonLibraries();
      }
      return;
    }

    if (_selectedLocalFolder != null) {
      setState(() {
        _selectedLocalFolder = null;
      });
      return;
    }

    if (_selectedPlaylistFolderId != null) {
      setState(() {
        _selectedPlaylistFolderId = null;
        _reorderingPlaylists = false;
      });
      return;
    }

    if (_selectedSection != null) {
      setState(() {
        _selectedSection = null;
      });
    }
  }

  /// True while this tab shows something a back gesture should close.
  bool get _hasBackTarget =>
      _searchingPlaylist ||
      _selectedLibrary != null ||
      _selectedLocalFolder != null ||
      _selectedPlaylistFolderId != null ||
      _selectedSection != null;

  @override
  Widget build(BuildContext context) {
    // Every tab stays alive while another one is shown, so the back handler
    // has to follow visibility. Without this, back on Home closed a Library
    // page nobody could see instead of leaving the tab.
    return TabBackScope(
      handler: _hasBackTarget ? _goBack : null,
      child: _buildTabContent(context),
    );
  }

  Widget _buildTabContent(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final isDark = settings.isDarkMode;
    if (widget.openLocalPlaylistId case final id?) {
      final local = context.watch<LocalLibraryService>();
      final playlist = local.getLibrary(id);
      if (playlist == null) {
        return Scaffold(
          appBar: AppBar(title: Text(AppStrings.of(context).localPlaylistLabel)),
          body: Center(child: Text(AppStrings.of(context).noTracksInPlaylist)),
          bottomNavigationBar: const PlayerBar(avoidBottomInset: true),
        );
      }
      final tracks = local.getLibraryTracks(id);
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: _buildLibraryDetail(
            isDark, settings, library: playlist, local: true, tracks: tracks,
            onBack: () => Navigator.of(context).maybePop(),
            onRemove: (index) async {
              final track = tracks[index];
              if (await local.removeTrackFromLibrary(id, track.id) && context.mounted) {
                AppToast.show(context, AppStrings.of(context).removedFromLibrary(track.title));
              }
            },
          ),
        ),
        bottomNavigationBar: const PlayerBar(avoidBottomInset: true),
      );
    }
    final addonService = context.watch<AddonService>();
    final hasAddonLibrary = addonService.supportsLibrary;
    final hasCache = context.watch<StreamCacheService>().isSupported;

    if (_selectedLibrary != null) {
      return _buildLibraryDetail(
        isDark, settings, library: _selectedLibrary!, local: _isLocalSelected,
        tracks: _libraryTracks, onBack: _goBack, onRemove: _removeTrackFromLibrary,
      );
    }
    if (_selectedLocalFolder != null) {
      return _buildLocalFolderDetail(isDark, settings, _selectedLocalFolder!);
    }
    if (_selectedPlaylistFolderId != null) {
      return _buildPlaylistFolderDetail(
          isDark, settings, _selectedPlaylistFolderId!);
    }
    if (_selectedSection != null) {
      return _buildSectionView(
        isDark,
        settings,
        _selectedSection!,
        hasAddonLibrary: hasAddonLibrary,
        hasCache: hasCache,
      );
    }

    return _buildLibraryHub(
      isDark,
      settings,
      hasAddonLibrary: hasAddonLibrary,
      hasCache: hasCache,
    );
  }

  Widget _buildLibraryHub(
    bool isDark,
    SettingsService settings, {
    required bool hasAddonLibrary,
    required bool hasCache,
  }) {
    final s = AppStrings.of(context);
    final localLib = context.watch<LocalLibraryService>();
    final localFolders = context.watch<LocalFolderService>();
    final streamCache = context.watch<StreamCacheService>();

    final favCount = localLib.getFavourites().length;
    final playlistCount = localLib.getLibraries().length;
    final albumCount = localLib.getSavedAlbums().length;
    final downloadCount = settings.downloadedCount;
    final folderCount = localFolders.folders.length;
    final localTrackCount = localFolders.totalTrackCount;
    final topPad = MediaQuery.paddingOf(context).top;

    final items = <_LibrarySectionItem>[
      _LibrarySectionItem(
        id: 'favourites',
        icon: Icons.favorite_rounded,
        title: s.likedSongs,
        subtitle: '$favCount ${favCount == 1 ? 'track' : 'tracks'}',
        accent: Colors.pinkAccent,
      ),
      _LibrarySectionItem(
        id: 'playlists',
        icon: Icons.queue_music_rounded,
        title: s.playlists,
        subtitle:
            '$playlistCount ${playlistCount == 1 ? 'playlist' : 'playlists'}',
      ),
      _LibrarySectionItem(
        id: 'albums',
        icon: Icons.album_rounded,
        title: s.albums,
        subtitle: '$albumCount ${albumCount == 1 ? 'album' : 'albums'}',
      ),
      _LibrarySectionItem(
        id: 'downloads',
        icon: Icons.download_done_rounded,
        title: s.downloads,
        subtitle: '$downloadCount ${downloadCount == 1 ? 'track' : 'tracks'}',
      ),
      const _LibrarySectionItem(
        id: 'listening_stats',
        icon: Icons.bar_chart_rounded,
        title: 'Listening stats',
        subtitle: 'Top songs and artists',
      ),
      if (localFolders.isSupported)
        _LibrarySectionItem(
          id: 'local_folders',
          icon: Icons.folder_rounded,
          title: s.localFolders,
          subtitle: folderCount == 0
              ? s.attachLocalFoldersSub
              : '$folderCount ${folderCount == 1 ? 'folder' : 'folders'} · $localTrackCount ${localTrackCount == 1 ? 'track' : 'tracks'}',
        ),
      if (hasAddonLibrary)
        _LibrarySectionItem(
          id: 'cloud',
          icon: Icons.cloud_queue_rounded,
          title: s.cloud,
          subtitle: _isLoadingAddon
              ? 'Loading...'
              : '${_addonLibraries.length} ${_addonLibraries.length == 1 ? 'library' : 'libraries'}',
        ),
      if (hasCache)
        _LibrarySectionItem(
          id: 'cache',
          icon: Icons.cached_rounded,
          title: s.cache,
          subtitle: '${streamCache.entryCount} cached',
        ),
    ];

    final layout = LibraryLayout.read(settings.libraryLayoutId);
    final savedOrder = layout == LibraryLayout.theme
        ? settings.librarySectionOrder : settings.hubOrder;
    items.sort((a, b) {
      final ia = savedOrder.indexOf(a.id);
      final ib = savedOrder.indexOf(b.id);
      if (ia == -1 && ib == -1) return 0;
      if (ia == -1) return 1;
      if (ib == -1) return -1;
      return ia.compareTo(ib);
    });

    if (layout != LibraryLayout.theme) {
      final hidden = settings.hubHidden;
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      final picker = ar ? 'تخطيط المكتبة' : 'Library layout';
      void customize() => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const LibraryLayoutPicker()));
      String? image(String id) {
        if (layout == LibraryLayout.minimal) return null;
        if (id == 'albums' && albumCount > 0) {
          final art = localLib.getSavedAlbums().first['artworkUrl'];
          if (art is String) return art;
        }
        if (id == 'playlists' && playlistCount > 0) {
          final playlist = localLib.getLibraries().first;
          final path = localLib.getLibraryArtwork(playlist.id);
          if (path != null && path.isNotEmpty) return path;
          final covers = localLib.getLibraryCovers(playlist.id, limit: 1);
          if (covers.isNotEmpty) return covers.first;
        }
        if (id == 'favourites' && favCount > 0) {
          return localLib.getFavourites().first.displayImage;
        }
        if (id == 'downloads' && downloadCount > 0) {
          final tracks = settings.getAvailableDownloadedTracks();
          if (tracks.isNotEmpty) return tracks.first.displayImage;
        }
        return null;
      }
      final shown = [
        for (final item in items)
          if (!hidden.contains(item.id))
            HubEntry(item.id, item.title, item.subtitle, item.icon, image(item.id)),
      ];
      return ListView(
        padding: EdgeInsets.fromLTRB(16, topPad > 14 ? topPad + 6 : 24, 16,
            LiquidGlassTheme.scrollBottomClearance(context, base: 24)),
        children: [
          Row(children: [
            Expanded(child: Text(s.library, style: Theme.of(context).textTheme.headlineMedium)),
            IconButton(tooltip: picker, onPressed: customize,
                icon: const Icon(Icons.tune_rounded)),
          ]),
          const SizedBox(height: 18),
          if (shown.isEmpty)
            OutlinedButton(onPressed: customize, child: Text(picker))
          else
            HubTiles(layout: layout, entries: shown, open: _openSection,
                columns: settings.libraryColumns, spacing: settings.librarySpacing),
        ],
      );
    }
    if (settings.uiStyle == AppUiStyle.outlinePop && !_reorderingHub) {
      return _buildOutlineHub(items, topPad, s);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            topPad > 14 ? topPad + 6 : 24,
            20,
            14,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  settings.uiStyle == AppUiStyle.monolith
                      ? s.library.toUpperCase()
                      : s.library,
                  style: TextStyle(
                    fontFamily: settings.uiStyle == AppUiStyle.mornye
                        ? 'Google Sans Flex'
                        : settings.uiStyle == AppUiStyle.monolith
                            ? 'LexendDeca'
                            : null,
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: settings.uiStyle == AppUiStyle.mornye ? 34 : 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: settings.uiStyle == AppUiStyle.mornye
                        ? -0.6
                        : (settings.uiStyle == AppUiStyle.monolith ? 1.4 : 0),
                  ),
                ),
              ),
              IconButton(
                tooltip: _reorderingHub ? s.doneLabel : 'Reorder',
                icon: Icon(
                  _reorderingHub ? Icons.check_rounded : Icons.reorder_rounded,
                  color: _reorderingHub
                      ? Theme.of(context).colorScheme.primary
                      : (isDark ? Colors.white60 : Colors.black54),
                ),
                onPressed: () =>
                    setState(() => _reorderingHub = !_reorderingHub),
              ),
            ],
          ),
        ),
        Expanded(
          child: FirstOpenListMotion(
            ids: [for (final item in items) item.id],
            builder: (context, reveal) => ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              LiquidGlassTheme.scrollBottomClearance(context, base: 24),
            ),
            proxyDecorator: (child, index, animation) => Material(
              color: Colors.transparent,
              elevation: 4,
              child: child,
            ),
            itemCount: items.length,
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex -= 1;
              if (oldIndex == newIndex) return;
              final reordered = List<_LibrarySectionItem>.from(items);
              final moved = reordered.removeAt(oldIndex);
              reordered.insert(newIndex, moved);
              final visibleIds = reordered.map((e) => e.id).toList();
              final hiddenIds =
                  savedOrder.where((id) => !visibleIds.contains(id)).toList();
              settings.setLibrarySectionOrder([...visibleIds, ...hiddenIds]);
            },
            itemBuilder: (context, index) {
              final item = items[index];
              final tile = Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildLibraryMenuTile(
                  item,
                  index,
                  isDark,
                  settings.uiStyle,
                ),
              );
              return KeyedSubtree(
                key: ValueKey('lib_hub_${item.id}'),
                child: _reorderingHub
                    ? tile
                    : ReorderableDelayedDragStartListener(
                        index: index,
                        child: reveal(item.id, tile),
                      ),
              );
            },
          ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutlineHub(
      List<_LibrarySectionItem> items, double topPad, AppStrings s) {
    const ink = ReferenceTheme.ink;
    return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark
            .copyWith(systemNavigationBarColor: ReferenceTheme.lavender),
        child: ColoredBox(
          color: ReferenceTheme.lavender,
          child: CustomPaint(
            painter: const OutlineDots(),
            child: SafeArea(
                top: false,
                bottom: false,
                child: LayoutBuilder(builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                  final columns = scale > 1.35 || box.maxWidth < 310
                      ? 1
                      : box.maxWidth >= 740
                          ? 3
                          : 2;
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16, topPad + 12, 20, 10),
                        sliver: SliverToBoxAdapter(
                            child: Column(
                          children: [
                            Container(
                              decoration: ReferenceTheme.outline(
                                  color: ink, radius: 20),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: const OutlineLibraryArt(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(children: [
                              Expanded(
                                  child: Text(s.library,
                                      style: const TextStyle(
                                          color: ink,
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -.8))),
                              Container(
                                decoration: ReferenceTheme.outline(
                                    radius: 14, depth: 3),
                                child: Material(
                                    type: MaterialType.transparency,
                                    child: IconButton(
                                      tooltip: 'Reorder',
                                      onPressed: () =>
                                          setState(() => _reorderingHub = true),
                                      icon: const Icon(Icons.reorder_rounded,
                                          color: ink),
                                    )),
                              ),
                            ]),
                          ],
                        )),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 20, 20),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisExtent: (77 * scale).clamp(77.0, 160.0),
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 11,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return Container(
                              decoration:
                                  ReferenceTheme.outline(radius: 15, depth: 3),
                              child: Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(15),
                                    onTap: () => _openSection(item.id),
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 5),
                                        child: Row(children: [
                                          Container(
                                            width: columns == 1 ||
                                                    box.maxWidth >= 360
                                                ? 42
                                                : 36,
                                            height: columns == 1 ||
                                                    box.maxWidth >= 360
                                                ? 42
                                                : 36,
                                            decoration: ReferenceTheme.outline(
                                              color: [
                                                ReferenceTheme.lime,
                                                ReferenceTheme.ice,
                                                ReferenceTheme.blush,
                                                ReferenceTheme.lavender
                                              ][index % 4],
                                              radius: 9,
                                              depth: 0,
                                            ),
                                            child: Icon(item.icon,
                                                color: ink, size: 21),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                              child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                Text(item.title,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        color: ink,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 13,
                                                        height: 1.1)),
                                                const SizedBox(height: 3),
                                                Text(item.subtitle,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        color:
                                                            Color(0xFF59505C),
                                                        fontSize: 11,
                                                        height: 1.1)),
                                              ])),
                                        ])),
                                  )),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                })),
          ),
        ));
  }

  Widget _buildLibraryMenuTile(
    _LibrarySectionItem item,
    int index,
    bool isDark,
    AppUiStyle style,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final accent = item.accent ??
        (style == AppUiStyle.beatboss ? AppTheme.primaryGreen : scheme.primary);
    final fg = isDark ? Colors.white : Colors.black;
    final muted = isDark ? Colors.white60 : Colors.black54;

    final inner = Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: accent.withValues(
                alpha: style == AppUiStyle.monolith ? 0.14 : 0.16),
            borderRadius: BorderRadius.circular(
              style == AppUiStyle.monolith ? 0 : 12,
            ),
            border: style == AppUiStyle.monolith
                ? Border.all(color: accent.withValues(alpha: 0.4))
                : null,
          ),
          child: Icon(item.icon, color: accent, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                style == AppUiStyle.monolith
                    ? item.title.toUpperCase()
                    : item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: style == AppUiStyle.monolith
                      ? 'LexendDeca'
                      : (style == AppUiStyle.mornye
                          ? 'Google Sans Flex'
                          : null),
                  color: fg,
                  fontSize: style == AppUiStyle.monolith ? 14 : 15.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: style == AppUiStyle.monolith ? 0.6 : 0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        if (_reorderingHub)
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.drag_handle_rounded, color: muted, size: 22),
            ),
          )
        else
          Icon(
            style == AppUiStyle.liquid
                ? CupertinoIcons.chevron_forward
                : Icons.chevron_right_rounded,
            color: muted,
            size: 20,
          ),
      ],
    );

    if (style == AppUiStyle.liquid) {
      return GestureDetector(
        onTap: () => _openSection(item.id),
        child: LiquidGlassTheme.glassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          radius: LiquidGlassTheme.radiusMedium,
          child: inner,
        ),
      );
    }

    final radius = switch (style) {
      AppUiStyle.monolith => 0.0,
      AppUiStyle.mornye => 14.0,
      AppUiStyle.aurora => 16.0,
      AppUiStyle.retroAnalog || AppUiStyle.monochrome => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => 10.0,
      AppUiStyle.softTouch => 18.0,
      AppUiStyle.soft3d => 14.0,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.liquid =>
        14.0,
    };

    final bg = switch (style) {
      AppUiStyle.monolith => MonolithTheme.surfaceRaised(isDark),
      AppUiStyle.mornye => MornyeTheme.cardBackground(isDark),
      AppUiStyle.aurora => AuroraTheme.cardBackground(isDark, scheme.primary),
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.liquid ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.softTouch ||
      AppUiStyle.soft3d =>
        AppTheme.cardBackground(isDark, style),
    };

    final border = switch (style) {
      AppUiStyle.monolith => Border.all(color: MonolithTheme.border(isDark)),
      AppUiStyle.mornye =>
        Border.all(color: MornyeTheme.hairlineBorder(isDark), width: 0.6),
      AppUiStyle.aurora =>
        Border.all(color: scheme.primary.withValues(alpha: 0.14)),
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss ||
      AppUiStyle.liquid ||
      AppUiStyle.retroAnalog ||
      AppUiStyle.cyberpunk ||
      AppUiStyle.amoledBlack ||
      AppUiStyle.monochrome ||
      AppUiStyle.softTouch ||
      AppUiStyle.soft3d =>
        Border.all(
          color: (isDark ? Colors.white : Colors.black)
              .withValues(alpha: style == AppUiStyle.amoledBlack ? 0.04 : 0.06),
        ),
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: () => _openSection(item.id),
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: border,
          ),
          child: inner,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    bool isDark,
    SettingsService settings, {
    List<Widget> actions = const [],
  }) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, topPad > 14 ? topPad + 2 : 12, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              settings.uiStyle == AppUiStyle.liquid
                  ? CupertinoIcons.back
                  : Icons.arrow_back_rounded,
              color: isDark ? Colors.white : Colors.black,
            ),
            onPressed: _goBack,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              settings.uiStyle == AppUiStyle.monolith
                  ? title.toUpperCase()
                  : title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: settings.uiStyle == AppUiStyle.mornye
                    ? 'Google Sans Flex'
                    : settings.uiStyle == AppUiStyle.monolith
                        ? 'LexendDeca'
                        : null,
                color: isDark ? Colors.white : Colors.black,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }

  Widget _buildSectionView(
    bool isDark,
    SettingsService settings,
    String section, {
    required bool hasAddonLibrary,
    required bool hasCache,
  }) {
    final s = AppStrings.of(context);
    final title = switch (section) {
      'favourites' => s.likedSongs,
      'playlists' => s.playlists,
      'albums' => s.albums,
      'downloads' => s.downloads,
      'listening_stats' => 'Listening stats',
      'local_folders' => s.localFolders,
      'cloud' => s.cloud,
      'cache' => s.cache,
      _ => s.library,
    };

    final Widget body = switch (section) {
      'favourites' => const FavouritesScreen(),
      'playlists' => _buildLocalLibraryList(isDark, settings),
      'albums' => _buildSavedAlbumsList(isDark, settings),
      'downloads' => const DownloadsScreen(),
      'listening_stats' => const ListeningStatsScreen(),
      'local_folders' => _buildLocalFoldersHub(isDark, settings),
      'cloud' => hasAddonLibrary
          ? _buildAddonLibraryList(isDark, settings)
          : const SizedBox.shrink(),
      'cache' => hasCache ? const CacheScreen() : const SizedBox.shrink(),
      _ => const SizedBox.shrink(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title,
          isDark,
          settings,
          actions: section == 'playlists' &&
                  settings.uiStyle == AppUiStyle.liquid
              ? _liquidPlaylistListActions()
              : section == 'local_folders'
                  ? [
                      IconButton(
                        tooltip: s.attachFolder,
                        icon: Icon(Icons.create_new_folder_outlined,
                            color: isDark ? Colors.white : Colors.black),
                        onPressed: () =>
                            context.read<LocalFolderService>().attachFolder(),
                      ),
                    ]
                  : const [],
        ),
        Expanded(child: body),
      ],
    );
  }

  Widget _buildLocalFoldersHub(bool isDark, SettingsService settings) {
    final s = AppStrings.of(context);
    final folderService = context.watch<LocalFolderService>();
    final folders = folderService.folders;
    final muted = isDark ? Colors.white60 : Colors.black54;
    final fg = isDark ? Colors.white : Colors.black;

    if (folders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_open_rounded, size: 56, color: muted),
              const SizedBox(height: 12),
              Text(
                s.noLocalFolders,
                style: TextStyle(
                    color: fg, fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                s.noLocalFoldersSub,
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: folderService.isScanning
                    ? null
                    : () => folderService.attachFolder(),
                icon: const Icon(Icons.create_new_folder_outlined),
                label: Text(s.attachFolder),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (folderService.isScanning)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              LiquidGlassTheme.scrollBottomClearance(context, base: 24),
            ),
            itemCount: folders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final f = folders[idx];
              final tileRadius = BorderRadius.circular(
                settings.uiStyle == AppUiStyle.monolith ? 0 : 12,
              );
              return Material(
                color: AppTheme.cardBackground(isDark, settings.uiStyle),
                borderRadius: tileRadius,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: tileRadius),
                  leading: const Icon(Icons.folder_rounded),
                  title: Text(
                    f.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${f.trackCount} ${f.trackCount == 1 ? 'track' : 'tracks'} · ${f.path}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: s.rescan,
                        icon:
                            Icon(Icons.refresh_rounded, color: muted, size: 20),
                        onPressed: folderService.isScanning
                            ? null
                            : () => folderService.rescanFolder(f.id),
                      ),
                      IconButton(
                        tooltip: s.removeFolder,
                        icon: Icon(Icons.delete_outline_rounded,
                            color: Colors.redAccent.withValues(alpha: 0.85),
                            size: 20),
                        onPressed: () => folderService.removeFolder(f.id),
                      ),
                    ],
                  ),
                  onTap: () => _openLocalFolder(f),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLocalFolderDetail(
    bool isDark,
    SettingsService settings,
    LocalFolderEntry folder,
  ) {
    final s = AppStrings.of(context);
    final folderService = context.watch<LocalFolderService>();
    final tracks = folderService.getTracksForFolder(folder.id);
    final player = context.read<AudioPlayerService>();

    return Column(
      children: [
        _buildSectionHeader(
          folder.name,
          isDark,
          settings,
          actions: [
            if (tracks.isNotEmpty)
              IconButton(
                tooltip: s.playAll,
                icon: Icon(Icons.play_arrow_rounded,
                    color: isDark ? Colors.white : Colors.black),
                onPressed: () => player.playAll(tracks),
              ),
            IconButton(
              tooltip: s.rescan,
              icon: Icon(Icons.refresh_rounded,
                  color: isDark ? Colors.white70 : Colors.black54),
              onPressed: folderService.isScanning
                  ? null
                  : () => folderService.rescanFolder(folder.id),
            ),
          ],
        ),
        if (folderService.isScanning)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: tracks.isEmpty
              ? Center(
                  child: Text(
                    s.noAudioFilesInFolder,
                    style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54),
                  ),
                )
              : FirstOpenListMotion(
                  ids: [for (final track in tracks) track.id],
                  builder: (context, reveal) => ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: LiquidGlassTheme.scrollBottomClearance(context,
                        base: 24),
                  ),
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return reveal(track.id, TrackListTile(
                      track: track,
                      tracks: tracks,
                      index: index,
                      onPlay: () => player.playAll(tracks, startIndex: index),
                    ));
                  },
                ),
                ),
        ),
      ],
    );
  }

  // ========== LOCAL LIBRARY LIST ==========
  Future<void> _importLocalPlaylists(String choice) async {
    final strings = AppStrings.of(context);
    final localService = context.read<LocalLibraryService>();
    if (choice == 'json') {
      final imported = await localService.importLibraries();
      if (mounted && imported > 0) {
        AppToast.show(context, strings.importedPlaylistsCount(imported));
      }
    } else if (choice == 'url_csv' && mounted) {
      PlaylistImportDialog.show(context);
    }
  }

  Future<void> _exportLocalPlaylists(String choice) async {
    final strings = AppStrings.of(context);
    final localService = context.read<LocalLibraryService>();
    final path = choice == 'csv'
        ? await localService.exportLibrariesCsv()
        : await localService.exportLibraries();
    if (mounted && path != null) {
      AppToast.show(context, strings.exportedToPath(path));
    }
  }

  List<Widget> _liquidPlaylistListActions() {
    final strings = AppStrings.of(context);
    final entries =
        context.watch<LocalLibraryService>().getTopLevelPlaylistEntries();
    return [
      if (entries.length > 1) ...[
        _liquidPlaylistAction(
          icon: _reorderingPlaylists
              ? CupertinoIcons.check_mark
              : CupertinoIcons.arrow_up_arrow_down,
          tooltip: _reorderingPlaylists ? strings.doneLabel : 'Reorder',
          emphasized: _reorderingPlaylists,
          onTap: () =>
              setState(() => _reorderingPlaylists = !_reorderingPlaylists),
        ),
        const SizedBox(width: 8),
      ],
      GlassPullDownButton(
        semanticLabel: '${strings.playlists} · ${strings.settings}',
        menuSemanticLabel: '${strings.playlists} · ${strings.settings}',
        buttonWidth: 40,
        buttonHeight: 40,
        icon: const Icon(CupertinoIcons.line_horizontal_3, size: 19),
        items: [
          GlassMenuItem(
            title: strings.newPlaylist,
            icon: const Icon(CupertinoIcons.add),
            onTap: () => _showCreateLibraryDialog(isLocal: true),
          ),
          GlassMenuItem(
            title: strings.importLabel,
            icon: const Icon(CupertinoIcons.square_arrow_down),
            onTap: () {},
            submenu: [
              GlassMenuItem(
                title: strings.importCsvOrUrl,
                icon: const Icon(CupertinoIcons.link),
                onTap: () => _importLocalPlaylists('url_csv'),
              ),
              GlassMenuItem(
                title: strings.importJsonBackup,
                icon: const Icon(CupertinoIcons.doc),
                onTap: () => _importLocalPlaylists('json'),
              ),
            ],
          ),
          GlassMenuItem(
            title: strings.exportLabel,
            icon: const Icon(CupertinoIcons.square_arrow_up),
            onTap: () {},
            submenu: [
              GlassMenuItem(
                title: strings.exportAllCsv,
                icon: const Icon(CupertinoIcons.table),
                onTap: () => _exportLocalPlaylists('csv'),
              ),
              GlassMenuItem(
                title: strings.exportJsonBackup,
                icon: const Icon(CupertinoIcons.doc),
                onTap: () => _exportLocalPlaylists('json'),
              ),
            ],
          ),
        ],
      ),
    ];
  }

  Widget _buildLocalLibraryList(bool isDark, SettingsService settings) {
    final localService = context.watch<LocalLibraryService>();
    final entries = localService.getTopLevelPlaylistEntries();
    final pinned = localService.pinnedPlaylistIds
        .map(localService.getLibrary).whereType<MusicLibrary>().toList();
    final pinnedIds = pinned.map((lib) => lib.id).toSet();
    final visible = entries.where((e) =>
        e.isFolder || !pinnedIds.contains(e.playlist?.id)).toList();
    final foldersByPlaylist = <String, String>{
      if (pinned.isNotEmpty)
        for (final folder in localService.getFolders())
          for (final id in folder.playlistIds) id: folder.id,
    };
    final liquid = settings.uiStyle == AppUiStyle.liquid;
    final bottomClearance =
        liquid ? LiquidGlassTheme.scrollBottomClearance(context, base: 4) : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!liquid) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _showCreateLibraryDialog(isLocal: true),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(AppStrings.of(context).newPlaylist),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: _importLocalPlaylists,
                  itemBuilder: (ctx) {
                    final s = AppStrings.of(ctx);
                    return [
                      PopupMenuItem(
                        value: 'url_csv',
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.table_chart_outlined,
                                size: 18),
                            title: Text(s.importCsvOrUrl),
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'json',
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading:
                                const Icon(Icons.data_object_rounded, size: 18),
                            title: Text(s.importJsonBackup),
                          ),
                        ),
                      ),
                    ];
                  },
                  child: IgnorePointer(
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      label: Text(AppStrings.of(context).importLabel),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.white70 : Colors.black87,
                        side: BorderSide(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.14),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: _exportLocalPlaylists,
                  itemBuilder: (ctx) {
                    final s = AppStrings.of(ctx);
                    return [
                      PopupMenuItem(
                        value: 'csv',
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.table_chart_outlined,
                                size: 18),
                            title: Text(s.exportAllCsv),
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'json',
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading:
                                const Icon(Icons.data_object_rounded, size: 18),
                            title: Text(s.exportJsonBackup),
                          ),
                        ),
                      ),
                    ];
                  },
                  child: IgnorePointer(
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.file_upload_outlined, size: 18),
                      label: Text(AppStrings.of(context).exportLabel),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.white70 : Colors.black87,
                        side: BorderSide(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.14),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                ),
                if (entries.length > 1)
                  IconButton(
                    tooltip: _reorderingPlaylists
                        ? AppStrings.of(context).doneLabel
                        : 'Reorder',
                    icon: Icon(
                      _reorderingPlaylists
                          ? Icons.check_rounded
                          : Icons.reorder_rounded,
                      color: _reorderingPlaylists
                          ? Theme.of(context).colorScheme.primary
                          : (isDark ? Colors.white60 : Colors.black54),
                    ),
                    onPressed: () => setState(
                        () => _reorderingPlaylists = !_reorderingPlaylists),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (!_reorderingPlaylists)
            TextButton.icon(
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(Localizations.localeOf(context).languageCode == 'ar'
                  ? 'قوائم التشغيل الذكية' : 'Smart playlists'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const SmartPlaylistsPage(),
              )),
            ),
          Expanded(
            child: entries.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.library_music_outlined,
                          size: 48,
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.of(context).noLocalPlaylistsYet,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white54 : Colors.black54),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.of(context).createOrImportPlaylistHint,
                          style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white38 : Colors.black38),
                        ),
                      ],
                    ),
                  )
                : (_reorderingPlaylists
                    ? ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        padding: liquid
                            ? EdgeInsets.only(bottom: bottomClearance)
                            : null,
                        itemCount: entries.length,
                        onReorder: (oldIndex, newIndex) => localService
                            .reorderTopLevelPlaylists(oldIndex, newIndex),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          final keyId = entry.isFolder
                              ? entry.folder!.id
                              : entry.playlist!.id;
                          final dragHandle = ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),
                          );
                          return KeyedSubtree(
                            key: ValueKey('pl_reord_$keyId'),
                            child: entry.isFolder
                                ? _wrapFolderDropTarget(
                                    folder: entry.folder!,
                                    localService: localService,
                                    isDark: isDark,
                                    settings: settings,
                                    trailingOverride: dragHandle,
                                  )
                                : _wrapPlaylistDragAndDrop(
                                    lib: entry.playlist!,
                                    localService: localService,
                                    isDark: isDark,
                                    settings: settings,
                                    trailingOverride: dragHandle,
                                  ),
                          );
                        },
                      )
                    : SilkyScroll(
                        builder: (context, controller, physics, _) =>
                            ListView.builder(
                          controller: controller,
                          physics: physics,
                          padding: liquid
                              ? EdgeInsets.only(bottom: bottomClearance)
                              : null,
                          itemCount: pinned.length + visible.length,
                          itemBuilder: (context, index) {
                            if (index < pinned.length) {
                              final lib = pinned[index];
                              final folder = foldersByPlaylist[lib.id];
                              return folder == null
                                  ? _wrapPlaylistDragAndDrop(
                                      lib: lib,
                                      localService: localService,
                                      isDark: isDark,
                                      settings: settings,
                                    )
                                  : _buildLibraryItem(lib, isDark, true, settings,
                                      insideFolderId: folder);
                            }
                            final entry = visible[index - pinned.length];
                            if (entry.isFolder) {
                              return _wrapFolderDropTarget(
                                folder: entry.folder!,
                                localService: localService,
                                isDark: isDark,
                                settings: settings,
                              );
                            }
                            return _wrapPlaylistDragAndDrop(
                              lib: entry.playlist!,
                              localService: localService,
                              isDark: isDark,
                              settings: settings,
                            );
                          },
                        ),
                      )),
          ),
        ],
      ),
    );
  }

  Widget _wrapFolderDropTarget({
    required PlaylistFolder folder,
    required LocalLibraryService localService,
    required bool isDark,
    required SettingsService settings,
    Widget? trailingOverride,
  }) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          !folder.playlistIds.contains(details.data),
      onAcceptWithDetails: (details) async {
        await localService.movePlaylistToFolder(details.data, folder.id);
        if (mounted) {
          AppToast.show(context, 'Added to "${folder.name}"');
        }
      },
      builder: (ctx, candidateData, _) => _buildPlaylistFolderItem(
        folder,
        isDark,
        settings,
        trailingOverride: trailingOverride,
        dropHighlight: candidateData.isNotEmpty,
      ),
    );
  }

  Widget _wrapPlaylistDragAndDrop({
    required MusicLibrary lib,
    required LocalLibraryService localService,
    required bool isDark,
    required SettingsService settings,
    Widget? trailingOverride,
  }) {
    final tile = DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != lib.id,
      onAcceptWithDetails: (details) async {
        await localService.createFolderFromPlaylists(details.data, lib.id);
        if (mounted) {
          AppToast.show(context, 'Created playlist folder');
        }
      },
      builder: (ctx, candidateData, _) => _buildLibraryItem(
        lib,
        isDark,
        true,
        settings,
        trailingOverride: trailingOverride,
        dropHighlight: candidateData.isNotEmpty,
      ),
    );
    final feedback = Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 280,
        child: Opacity(
          opacity: 0.92,
          child: _buildLibraryItem(lib, isDark, true, settings),
        ),
      ),
    );
    final ghost = Opacity(opacity: 0.35, child: tile);

    if (PlatformHelper.isWindows ||
        PlatformHelper.isLinux ||
        PlatformHelper.isMacOS) {
      return Draggable<String>(
        data: lib.id,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: feedback,
        childWhenDragging: ghost,
        child: tile,
      );
    }
    return LongPressDraggable<String>(
      data: lib.id,
      delay: const Duration(milliseconds: 200),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: feedback,
      childWhenDragging: ghost,
      child: tile,
    );
  }

  // ========== ADDON LIBRARY LIST ==========
  Widget _buildAddonLibraryList(bool isDark, SettingsService settings) {
    final supportsCloud = context.watch<AddonService>().supportsLibrary;
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: [
              if (settings.uiStyle == AppUiStyle.liquid)
                GlassButton.custom(
                  onTap: supportsCloud
                      ? () => _showCreateLibraryDialog(isLocal: false)
                      : () => _showCreateLibraryDialog(isLocal: true),
                  style: GlassButtonStyle.prominent,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 19),
                  height: 38,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.add, size: 17),
                        const SizedBox(width: 6),
                        Text(
                          supportsCloud
                              ? s.newCloudPlaylist
                              : s.newLocalPlaylist,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: supportsCloud
                      ? () => _showCreateLibraryDialog(isLocal: false)
                      : () => _showCreateLibraryDialog(isLocal: true),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                      supportsCloud ? s.newCloudPlaylist : s.newLocalPlaylist),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    textStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                color: isDark ? Colors.white60 : Colors.black54,
                tooltip: s.refreshCloudLibrary,
                onPressed: _loadAddonLibraries,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoadingAddon
                ? Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.primaryGreen))
                : _addonLibraries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              size: 48,
                              color: isDark ? Colors.white24 : Colors.black26,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.noCloudPlaylistsFound,
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isDark ? Colors.white54 : Colors.black54),
                            ),
                          ],
                        ),
                      )
                    : SilkyScroll(
                        builder: (context, controller, physics, _) =>
                            ListView.builder(
                          controller: controller,
                          physics: physics,
                          itemCount: _addonLibraries.length,
                          itemBuilder: (context, index) => _buildLibraryItem(
                            _addonLibraries[index],
                            isDark,
                            false,
                            settings,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedAlbumsList(bool isDark, SettingsService settings) {
    final localService = context.watch<LocalLibraryService>();
    final albums = localService.getSavedAlbums();
    final radius = BorderRadius.circular(
      settings.uiStyle == AppUiStyle.aurora
          ? 16
          : (settings.uiStyle == AppUiStyle.mornye
              ? MornyeTheme.radiusCard
              : settings.cardRadius),
    );

    if (albums.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.album_outlined,
              size: 48,
              color: isDark ? Colors.white24 : Colors.black26,
            ),
            const SizedBox(height: 12),
            Text(
              'No saved albums yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Open any album and tap Save to keep it here',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
            ),
          ],
        ),
      );
    }

    if (settings.uiStyle == AppUiStyle.aurora ||
        settings.uiStyle == AppUiStyle.mornye) {
      final isAurora = settings.uiStyle == AppUiStyle.aurora;
      final scheme = Theme.of(context).colorScheme;
      return SilkyScroll(
        builder: (context, controller, physics, _) => GridView.builder(
          controller: controller,
          physics: physics,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 190,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 0.78,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            final id = (album['id'] as String?) ?? '';
            final addonId = (album['addonId'] as String?) ?? '';
            final title = (album['title'] as String?) ?? 'Album';
            final artist = album['artist'] as String?;
            final artworkUrl = album['artworkUrl'] as String?;

            void openAlbum() => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddonDetailScreen(
                      id: id,
                      type: AddonDetailType.album,
                      addonId: addonId,
                      initialTitle: title,
                      initialArtwork: artworkUrl,
                    ),
                  ),
                );

            final cover = ClipRRect(
              borderRadius: BorderRadius.circular(isAurora ? 16 : 10),
              child: AspectRatio(
                aspectRatio: 1,
                child: artworkUrl != null && artworkUrl.isNotEmpty
                    ? Image.network(artworkUrl, fit: BoxFit.cover)
                    : Container(
                        color: isDark ? Colors.white10 : Colors.black12,
                        child: const Icon(Icons.album_rounded, size: 42),
                      ),
              ),
            );

            if (isAurora) {
              return Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  onTap: openAlbum,
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        cover,
                        const SizedBox(height: 8),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                        if (artist != null && artist.isNotEmpty)
                          Text(
                            artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return GestureDetector(
              onTap: openAlbum,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: MornyeTheme.hairlineBorder(isDark),
                        width: 0.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.45 : 0.14),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: cover,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  if (artist != null && artist.isNotEmpty)
                    Text(
                      artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
    }

    return SilkyScroll(
      builder: (context, controller, physics, _) => ListView.builder(
        controller: controller,
        physics: physics,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        itemCount: albums.length,
        itemBuilder: (context, index) {
          final album = albums[index];
          final id = (album['id'] as String?) ?? '';
          final addonId = (album['addonId'] as String?) ?? '';
          final title = (album['title'] as String?) ?? 'Album';
          final artist = album['artist'] as String?;
          final artworkUrl = album['artworkUrl'] as String?;
          final rawTracks = (album['tracks'] as List?) ?? const [];

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground(isDark, settings.uiStyle),
              borderRadius: radius,
              border: Border.all(
                color: settings.uiStyle == AppUiStyle.mornye
                    ? MornyeTheme.hairlineBorder(isDark)
                    : (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.06),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: artworkUrl != null && artworkUrl.isNotEmpty
                        ? Image.network(
                            artworkUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _fallbackArtBox(isDark, true, false),
                          )
                        : _fallbackArtBox(isDark, true, false),
                  ),
                ),
                title: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  [
                    if (artist != null && artist.isNotEmpty) artist,
                    AppStrings.of(context).nSongs(rawTracks.length),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black54,
                    fontSize: 12.5,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (rawTracks.isNotEmpty)
                      IconButton(
                        icon: Icon(
                          Icons.play_arrow_rounded,
                          color: AppTheme.primaryGreen,
                        ),
                        onPressed: () {
                          final tracks = rawTracks
                              .whereType()
                              .map((e) =>
                                  Track.fromJson(Map<String, dynamic>.from(e)))
                              .toList();
                          if (tracks.isNotEmpty) {
                            context.read<AudioPlayerService>().playAll(tracks);
                          }
                        },
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.bookmark_remove_outlined,
                        size: 20,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                      onPressed: () => localService.removeSavedAlbum(id),
                    ),
                  ],
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddonDetailScreen(
                      id: id,
                      type: AddonDetailType.album,
                      addonId: addonId,
                      initialTitle: title,
                      initialArtwork: artworkUrl,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCollageOrIcon(
      MusicLibrary lib, bool isDark, bool isLocal, bool isSystem) {
    final customPath = isLocal
        ? context.read<LocalLibraryService>().getLibraryArtwork(lib.id)
        : null;
    if (!kIsWeb &&
        customPath != null &&
        customPath.isNotEmpty &&
        PlatformHelper.fileExists(customPath)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 52,
          height: 52,
          child: PlatformHelper.buildLocalFileImage(
            customPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                _fallbackArtBox(isDark, isLocal, isSystem),
          ),
        ),
      );
    }
    final covers = isLocal
        ? context
            .read<LocalLibraryService>()
            .getLibraryTracks(lib.id)
            .map((t) => t.displayImage)
            .where((u) => u.isNotEmpty)
            .take(4)
            .toList()
        : const <String>[];

    if (covers.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 52,
          height: 52,
          child: covers.length < 4
              ? Image.network(
                  covers.first,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _fallbackArtBox(isDark, isLocal, isSystem),
                )
              : GridView.count(
                  crossAxisCount: 2,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (final c in covers)
                      Image.network(
                        c,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.06),
                        ),
                      ),
                  ],
                ),
        ),
      );
    }
    return _fallbackArtBox(isDark, isLocal, isSystem);
  }

  Widget _fallbackArtBox(bool isDark, bool isLocal, bool isSystem) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        isLocal
            ? Icons.queue_music_rounded
            : (isSystem ? Icons.favorite_rounded : Icons.cloud_outlined),
        color: isSystem
            ? AppTheme.primaryGreen
            : (isDark ? Colors.white70 : Colors.black54),
        size: 24,
      ),
    );
  }

  Widget _buildLibraryItem(
    MusicLibrary lib,
    bool isDark,
    bool isLocal,
    SettingsService settings, {
    Widget? trailingOverride,
    bool dropHighlight = false,
    String? insideFolderId,
  }) {
    final addonService = context.read<AddonService>();
    final isSystem = !isLocal && addonService.isSystemLibrary(lib.name);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final pins = isLocal
        ? context.read<LocalLibraryService>().pinnedPlaylistIds : const <String>[];
    final pinned = pins.contains(lib.id);
    final liquid = settings.uiStyle == AppUiStyle.liquid;
    final radius = BorderRadius.circular(
      liquid
          ? LiquidGlassTheme.radiusMedium
          : settings.uiStyle == AppUiStyle.aurora
              ? 16
              : (settings.uiStyle == AppUiStyle.mornye
                  ? MornyeTheme.radiusCard
                  : settings.cardRadius),
    );
    final s = AppStrings.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    final content = Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => _loadLibraryTracks(lib, isLocal),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _buildCollageOrIcon(lib, isDark, isLocal, isSystem),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lib.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (pinned) ar ? 'مثبتة' : 'Pinned',
                        isLocal
                            ? s.localPlaylistLabel
                            : (addonService.libraryAddonName != null
                                ? '${s.cloudPlaylistLabel} · ${addonService.libraryAddonName}'
                                : s.cloudPlaylistLabel),
                        if (lib.trackCount != null) s.nSongs(lib.trackCount!),
                      ].join(' · '),
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontSize: 12.5,
                      ),
                      maxLines: liquid ? 1 : null,
                      overflow: liquid ? TextOverflow.ellipsis : null,
                    ),
                  ],
                ),
              ),
              if (trailingOverride != null)
                trailingOverride
              else if (!isSystem)
                PopupMenuButton<String>(
                  icon: Icon(
                    liquid ? CupertinoIcons.ellipsis : Icons.more_vert_rounded,
                    size: 20,
                    color: liquid
                        ? (isDark ? Colors.white70 : Colors.black54)
                        : (isDark ? Colors.white38 : Colors.black38),
                  ),
                  onSelected: (value) async {
                    if (isLocal && (value == 'pin' || value == 'unpin')) {
                      try {
                        await context.read<LocalLibraryService>()
                            .setPlaylistPinned(lib.id, value == 'pin');
                      } catch (_) {
                        if (mounted) {
                          AppToast.show(context, ar ? 'تعذّر تحديث التثبيت' : 'Could not update pins');
                        }
                      }
                    } else if (value == 'duplicate' && isLocal) {
                      await _duplicatePlaylist(lib);
                    } else if (value == 'rename') {
                      _showEditLibraryDialog(lib, isLocal);
                    } else if (value == 'change_cover' && isLocal) {
                      final res = await FilePicker.platform.pickFiles(
                        type: FileType.image,
                      );
                      final path = res?.files.single.path;
                      if (path != null && mounted) {
                        await context
                            .read<LocalLibraryService>()
                            .setLibraryArtwork(lib.id, path);
                      }
                    } else if (value == 'reset_cover' && isLocal) {
                      await context
                          .read<LocalLibraryService>()
                          .setLibraryArtwork(lib.id, null);
                    } else if (value == 'move_to_folder' && isLocal) {
                      await _showMoveToFolderDialog(lib);
                    } else if (value == 'move_out' &&
                        isLocal &&
                        insideFolderId != null) {
                      await context
                          .read<LocalLibraryService>()
                          .removePlaylistFromFolder(lib.id, insideFolderId);
                    } else if (value == 'export_csv') {
                      final tracks = isLocal
                          ? context
                              .read<LocalLibraryService>()
                              .getLibraryTracks(lib.id)
                          : await context
                              .read<AddonService>()
                              .getLibraryTracks(lib.id);
                      if (!mounted) return;
                      final path = await context
                          .read<LocalLibraryService>()
                          .exportPlaylistCsv(lib.name, tracks);
                      if (mounted && path != null) {
                        AppToast.show(context, s.exportedToPath(path));
                      }
                    } else if (value == 'download') {
                      final tracks = isLocal
                          ? context
                              .read<LocalLibraryService>()
                              .getLibraryTracks(lib.id)
                          : await context
                              .read<AddonService>()
                              .getLibraryTracks(lib.id);
                      if (!mounted) return;
                      if (tracks.isEmpty) {
                        AppToast.show(
                            context,
                            ar
                                ? 'القائمة فاضية'
                                : 'This playlist has no songs yet');
                        return;
                      }
                      await showDialog<void>(
                        context: context,
                        builder: (_) => BatchDownloadDialog(
                          tracks: tracks,
                          playlist: DownloadedPlaylist(
                            id: isLocal
                                ? 'local:${lib.id}'
                                : 'cloud:${context.read<AddonService>().activeAddonId}:${lib.id}',
                            name: lib.name,
                            trackIds:
                                tracks.map((track) => track.id).toSet().toList(),
                          ),
                        ),
                      );
                    } else if (value == 'delete') {
                      _confirmDeleteLibrary(lib, isLocal);
                    }
                  },
                  itemBuilder: (_) => [
                    if (isLocal)
                      PopupMenuItem(
                        value: pinned ? 'unpin' : 'pin',
                        child: Row(children: [
                          Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined, size: 18),
                          const SizedBox(width: 10),
                          Flexible(child: Text(pinned
                              ? (ar ? 'إلغاء التثبيت' : 'Unpin playlist')
                              : (ar ? 'تثبيت القائمة' : 'Pin playlist'))),
                        ]),
                      ),
                    if (pinned && pins.first != lib.id)
                      PopupMenuItem(
                        value: 'pin',
                        child: Row(children: [
                          const Icon(Icons.vertical_align_top, size: 18),
                          const SizedBox(width: 10),
                          Flexible(child: Text(ar ? 'إلى أعلى المثبتات' : 'Move to top of pins')),
                        ]),
                      ),
                    PopupMenuItem(
                      value: 'download',
                      child: Row(
                        children: [
                          const Icon(Icons.download_rounded, size: 18),
                          const SizedBox(width: 10),
                          Text(s.downloadAll),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'export_csv',
                      child: Row(
                        children: [
                          const Icon(Icons.table_chart_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(s.exportCsv),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(s.renameLabel),
                        ],
                      ),
                    ),
                    if (isLocal)
                      PopupMenuItem(
                        value: 'duplicate',
                        child: Row(children: [
                          const Icon(Icons.copy_rounded, size: 18),
                          const SizedBox(width: 10),
                          Flexible(child: Text(
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? 'نسخ قائمة التشغيل'
                                : 'Duplicate playlist',
                          )),
                        ]),
                      ),
                    if (isLocal)
                      const PopupMenuItem(
                        value: 'change_cover',
                        child: Row(
                          children: [
                            Icon(Icons.image_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Change cover'),
                          ],
                        ),
                      ),
                    if (isLocal &&
                        context
                                .read<LocalLibraryService>()
                                .getLibraryArtwork(lib.id) !=
                            null)
                      const PopupMenuItem(
                        value: 'reset_cover',
                        child: Row(
                          children: [
                            Icon(Icons.hide_image_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Reset cover'),
                          ],
                        ),
                      ),
                    if (isLocal && insideFolderId == null)
                      const PopupMenuItem(
                        value: 'move_to_folder',
                        child: Row(
                          children: [
                            Icon(Icons.create_new_folder_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Move to folder...'),
                          ],
                        ),
                      ),
                    if (isLocal && insideFolderId != null)
                      const PopupMenuItem(
                        value: 'move_out',
                        child: Row(
                          children: [
                            Icon(Icons.drive_file_move_rtl_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Move out of folder'),
                          ],
                        ),
                      ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline,
                              size: 18, color: Colors.redAccent),
                          const SizedBox(width: 10),
                          Text(s.deleteLabel,
                              style: const TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (liquid) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: LiquidGlassTheme.glassSurface(
          radius: LiquidGlassTheme.radiusMedium,
          child: dropHighlight
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.14),
                    borderRadius: radius,
                    border: Border.all(color: primary, width: 1.8),
                  ),
                  child: content,
                )
              : content,
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: dropHighlight
            ? primary.withValues(alpha: 0.14)
            : AppTheme.cardBackground(isDark, settings.uiStyle),
        borderRadius: radius,
        border: Border.all(
          color: dropHighlight
              ? primary
              : (settings.uiStyle == AppUiStyle.mornye
                  ? MornyeTheme.hairlineBorder(isDark)
                  : (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: 0.06)),
          width: dropHighlight ? 1.8 : 1.0,
        ),
      ),
      child: content,
    );
  }

  Widget _buildFolderArtwork(
    PlaylistFolder folder,
    bool isDark,
    LocalLibraryService localService,
  ) {
    final customPath = folder.coverPath;
    Widget base;
    if (!kIsWeb &&
        customPath != null &&
        customPath.isNotEmpty &&
        PlatformHelper.fileExists(customPath)) {
      base = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 52,
          height: 52,
          child: PlatformHelper.buildLocalFileImage(
            customPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _folderFallbackArt(isDark),
          ),
        ),
      );
    } else {
      final covers = <String>[];
      for (final pid in folder.playlistIds) {
        for (final t in localService.getLibraryTracks(pid)) {
          if (t.displayImage.isNotEmpty) {
            covers.add(t.displayImage);
            if (covers.length >= 4) break;
          }
        }
        if (covers.length >= 4) break;
      }
      if (covers.isNotEmpty) {
        base = ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 52,
            height: 52,
            child: covers.length < 4
                ? Image.network(
                    covers.first,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _folderFallbackArt(isDark),
                  )
                : GridView.count(
                    crossAxisCount: 2,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (final c in covers)
                        Image.network(
                          c,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.06),
                          ),
                        ),
                    ],
                  ),
          ),
        );
      } else {
        base = _folderFallbackArt(isDark);
      }
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        base,
        Positioned(
          right: -3,
          bottom: -3,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark ? Colors.black : Colors.white,
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.folder_rounded,
              size: 11,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }

  Widget _folderFallbackArt(bool isDark) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.folder_rounded,
        color: Theme.of(context).colorScheme.primary,
        size: 26,
      ),
    );
  }

  Widget _buildPlaylistFolderItem(
    PlaylistFolder folder,
    bool isDark,
    SettingsService settings, {
    Widget? trailingOverride,
    bool dropHighlight = false,
  }) {
    final localService = context.read<LocalLibraryService>();
    final allLibs = {for (final l in localService.getLibraries()) l.id: l};
    final count = folder.playlistIds.where(allLibs.containsKey).length;
    final primary = Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(
      settings.uiStyle == AppUiStyle.aurora
          ? 16
          : (settings.uiStyle == AppUiStyle.mornye
              ? MornyeTheme.radiusCard
              : settings.cardRadius),
    );
    final s = AppStrings.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: dropHighlight
            ? primary.withValues(alpha: 0.14)
            : AppTheme.cardBackground(isDark, settings.uiStyle),
        borderRadius: radius,
        border: Border.all(
          color: dropHighlight
              ? primary
              : (settings.uiStyle == AppUiStyle.mornye
                  ? MornyeTheme.hairlineBorder(isDark)
                  : (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: 0.08)),
          width: dropHighlight ? 1.8 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _openPlaylistFolder(folder.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                _buildFolderArtwork(folder, isDark, localService),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'FOLDER',
                              style: TextStyle(
                                color: primary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Folder · $count ${count == 1 ? 'playlist' : 'playlists'}',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailingOverride != null)
                  trailingOverride
                else
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                    onSelected: (value) async {
                      if (value == 'rename') {
                        _showRenameFolderDialog(folder);
                      } else if (value == 'change_cover') {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                        );
                        final path = res?.files.single.path;
                        if (path != null && mounted) {
                          await localService.setFolderArtwork(folder.id, path);
                        }
                      } else if (value == 'reset_cover') {
                        await localService.setFolderArtwork(folder.id, null);
                      } else if (value == 'disband') {
                        await localService.disbandFolder(folder.id);
                        if (mounted) {
                          AppToast.show(context, 'Disbanded "${folder.name}"');
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18),
                            const SizedBox(width: 10),
                            Text(s.renameLabel),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'change_cover',
                        child: Row(
                          children: [
                            Icon(Icons.image_outlined, size: 18),
                            SizedBox(width: 10),
                            Text('Change cover'),
                          ],
                        ),
                      ),
                      if (folder.coverPath != null)
                        const PopupMenuItem(
                          value: 'reset_cover',
                          child: Row(
                            children: [
                              Icon(Icons.hide_image_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Reset cover'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'disband',
                        child: Row(
                          children: [
                            Icon(Icons.folder_off_outlined,
                                size: 18, color: Colors.orangeAccent),
                            SizedBox(width: 10),
                            Text('Disband folder',
                                style: TextStyle(color: Colors.orangeAccent)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistFolderDetail(
    bool isDark,
    SettingsService settings,
    String folderId,
  ) {
    final localService = context.watch<LocalLibraryService>();
    final folder =
        localService.getFolders().where((f) => f.id == folderId).firstOrNull;
    if (folder == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedPlaylistFolderId == folderId) {
          setState(() => _selectedPlaylistFolderId = null);
        }
      });
      return const SizedBox.shrink();
    }
    final libById = {for (final l in localService.getLibraries()) l.id: l};
    final items = [
      for (final pid in folder.playlistIds)
        if (libById[pid] != null) libById[pid]!,
    ];

    return Column(
      children: [
        _buildSectionHeader(
          folder.name,
          isDark,
          settings,
          actions: [
            if (items.length > 1)
              IconButton(
                tooltip: _reorderingPlaylists
                    ? AppStrings.of(context).doneLabel
                    : 'Reorder',
                icon: Icon(
                  _reorderingPlaylists
                      ? Icons.check_rounded
                      : Icons.reorder_rounded,
                  color: _reorderingPlaylists
                      ? Theme.of(context).colorScheme.primary
                      : (isDark ? Colors.white70 : Colors.black54),
                ),
                onPressed: () => setState(
                    () => _reorderingPlaylists = !_reorderingPlaylists),
              ),
            IconButton(
              tooltip: 'Rename folder',
              icon: Icon(Icons.edit_outlined,
                  color: isDark ? Colors.white70 : Colors.black54),
              onPressed: () => _showRenameFolderDialog(folder),
            ),
            IconButton(
              tooltip: 'Disband folder',
              icon: const Icon(Icons.folder_off_outlined,
                  color: Colors.orangeAccent),
              onPressed: () async {
                await localService.disbandFolder(folder.id);
                if (mounted) {
                  setState(() => _selectedPlaylistFolderId = null);
                  AppToast.show(context, 'Disbanded "${folder.name}"');
                }
              },
            ),
          ],
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'Folder is empty',
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                )
              : (_reorderingPlaylists
                  ? ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        LiquidGlassTheme.scrollBottomClearance(context,
                            base: 24),
                      ),
                      itemCount: items.length,
                      onReorder: (oldIdx, newIdx) => localService
                          .reorderFolderPlaylists(folder.id, oldIdx, newIdx),
                      itemBuilder: (ctx, i) => KeyedSubtree(
                        key: ValueKey('f_pl_${items[i].id}'),
                        child: _buildLibraryItem(
                          items[i],
                          isDark,
                          true,
                          settings,
                          insideFolderId: folder.id,
                          trailingOverride: ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : SilkyScroll(
                      builder: (context, controller, physics, _) =>
                          ListView.builder(
                        controller: controller,
                        physics: physics,
                        padding: EdgeInsets.fromLTRB(
                          20,
                          12,
                          20,
                          LiquidGlassTheme.scrollBottomClearance(context,
                              base: 24),
                        ),
                        itemCount: items.length,
                        itemBuilder: (ctx, i) => _buildLibraryItem(
                          items[i],
                          isDark,
                          true,
                          settings,
                          insideFolderId: folder.id,
                        ),
                      ),
                    )),
        ),
      ],
    );
  }

  Future<void> _showRenameFolderDialog(PlaylistFolder folder) async {
    final ctrl = TextEditingController(text: folder.name);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Folder'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Folder name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.of(ctx).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.of(ctx).saveLabel),
          ),
        ],
      ),
    );
    final newName = ctrl.text.trim();
    ctrl.dispose();
    if (saved == true && newName.isNotEmpty && mounted) {
      await context
          .read<LocalLibraryService>()
          .renameFolder(folder.id, newName);
    }
  }

  Future<void> _showMoveToFolderDialog(MusicLibrary lib) async {
    final localService = context.read<LocalLibraryService>();
    final folders = localService.getFolders();
    final others = localService
        .getLibraries()
        .where((l) => l.id != lib.id)
        .toList();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Move "${lib.name}" to Folder'),
        content: SizedBox(
          width: 340,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (folders.isNotEmpty) ...[
                  const Text('Existing Folders',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final f in folders)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.folder_rounded),
                      title: Text(f.name),
                      subtitle: Text('${f.playlistIds.length} playlists'),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await localService.movePlaylistToFolder(lib.id, f.id);
                        if (mounted) {
                          AppToast.show(context, 'Added to "${f.name}"');
                        }
                      },
                    ),
                  const Divider(),
                ],
                if (others.isNotEmpty) ...[
                  const Text('Pair with Playlist (New Folder)',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final other in others)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.queue_music_rounded),
                      title: Text(other.name),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await localService.createFolderFromPlaylists(
                            lib.id, other.id);
                        if (mounted) {
                          AppToast.show(context, 'Created playlist folder');
                        }
                      },
                    ),
                ],
                if (folders.isEmpty && others.isEmpty)
                  const Text('Create another playlist first to form a folder.'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppStrings.of(ctx).cancel),
          ),
        ],
      ),
    );
  }

  // ========== LIBRARY DETAILS ==========
  /// Which slice of a playlist or album is on screen. Purely a view filter:
  /// it never changes the stored order or what a bulk action receives.
  String _collectionFilter = 'all';

  Widget _buildLibraryDetail(
    bool isDark,
    SettingsService settings, {
    required MusicLibrary library,
    required bool local,
    required List<Track>? tracks,
    required VoidCallback onBack,
    required ValueChanged<int> onRemove,
  }) {
    final player = context.read<AudioPlayerService>();
    final liquid = settings.uiStyle == AppUiStyle.liquid;
    final hasTracks = tracks != null && tracks.isNotEmpty;
    final s = AppStrings.of(context);
    if (local && hasTracks && _searchingPlaylist) {
      return _playlistMatches(library, tracks, liquid, onRemove);
    }
    final localLibrary = context.read<LocalLibraryService>();
    final allTracks = tracks ?? const <Track>[];
    final filtered = switch (_collectionFilter) {
      'liked' => [
          for (final track in allTracks)
            if (localLibrary.isFavourite(track.id)) track,
        ],
      'downloaded' => [
          for (final track in allTracks)
            if (settings.isDownloaded(track.id)) track,
        ],
      _ => allTracks,
    };
    // A total is only honest when every track has a known length. A local
    // playlist whose files carry no duration would otherwise advertise the sum
    // of the few it knows, which reads as a plain wrong number ("13 songs ·
    // 1 min"). Unknown lengths are left out rather than guessed.
    final durationsKnown = tracks != null &&
        tracks.isNotEmpty &&
        tracks.every((t) => (t.duration ?? 0) > 0);
    final totalSecs = durationsKnown
        ? tracks.fold<int>(0, (sum, t) => sum + (t.duration ?? 0))
        : 0;
    final mins = totalSecs ~/ 60;
    final hrs = mins ~/ 60;
    final durLabel =
        hrs > 0 ? '${hrs}h ${mins % 60}m' : (mins > 0 ? '$mins min' : '');

    final header = settings.playlistHeader;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    Widget hero(CollectionTreatment treatment, {bool preview = false}) {
      final items = tracks!;
      final cover = items.firstWhere((t) => t.displayImage.isNotEmpty,
          orElse: () => items.first);
      return CollectionHero(
        treatment: treatment,
        title: library.name,
        category: rtl
            ? (local ? 'قائمة تشغيل محلية' : 'قائمة تشغيل سحابية')
            : (local ? s.localPlaylistLabel : s.cloudPlaylistLabel),
        byline: [
          rtl ? 'عدد الأغاني: ${items.length}' : s.nSongs(items.length),
          if (durLabel.isNotEmpty) rtl ? '$mins دقيقة' : durLabel,
        ].join(' · '),
        artwork: CoverArt(imageUrl: cover.displayImage, seed: library.name),
        playLabel: rtl ? 'تشغيل' : s.playLabel,
        shuffleLabel: rtl ? 'تشغيل عشوائي' : s.shuffleLabel,
        onPlay: preview ? () {} : () => player.playAll(items),
        onShuffle: preview ? () {} : () => player.playAllShuffled(items),
      );
    }

    final downloadTracks = tracks ?? const <Track>[];
    BatchDownloadDialog playlistDownloadDialog(BuildContext _) =>
        BatchDownloadDialog(
          tracks: downloadTracks,
          playlist: DownloadedPlaylist(
            id: local
                ? 'local:${library.id}'
                : 'cloud:${context.read<AddonService>().activeAddonId}:${library.id}',
            name: library.name,
            trackIds: downloadTracks.map((track) => track.id).toSet().toList(),
          ),
        );

    final transferActions = <Widget>[
      IconButton(
        icon: const Icon(Icons.download_rounded),
        color: isDark ? Colors.white70 : Colors.black54,
        tooltip: s.downloadAll,
        onPressed: () {
          showDialog(
            context: context,
            builder: playlistDownloadDialog,
          );
        },
      ),
      if (local)
        IconButton(
          icon: const Icon(Icons.cloud_upload_outlined),
          color: AppTheme.primaryGreen,
          tooltip: s.syncToCloud,
          onPressed: () => _handleSync(context, downloadTracks),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (liquid)
                _liquidPlaylistAction(
                  icon: CupertinoIcons.chevron_back,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onTap: onBack,
                )
              else
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: isDark ? Colors.white : Colors.black,
                  onPressed: onBack,
                ),
              SizedBox(width: liquid ? 12 : 6),
              if (header != null && hasTracks) ...[
                const Spacer(),
                if (!liquid) ...[
                  ...transferActions,
                ],
              ] else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        library.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          local ? s.localPlaylistLabel : s.cloudPlaylistLabel,
                          if (tracks != null) s.nSongs(tracks.length),
                          if (durLabel.isNotEmpty) durLabel,
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark ? Colors.white54 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              if (local && hasTracks)
                IconButton(
                  tooltip: rtl ? 'بحث في القائمة' : 'Search playlist',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => _openPlaylistSearch(),
                ),
              if (hasTracks)
                IconButton(
                  tooltip: rtl ? 'ترويسة قائمة التشغيل' : 'Playlist header',
                  icon: const Icon(Icons.view_agenda_outlined),
                  onPressed: () => PlaylistHeaderPicker.edit(
                      context, settings, (choice) => hero(choice, preview: true)),
                ),
              if (liquid && hasTracks) ...[
                const SizedBox(width: 8),
                GlassPullDownButton(
                  semanticLabel: '${s.playlistLabel} · ${s.settings}',
                  buttonWidth: 40,
                  buttonHeight: 40,
                  icon: const Icon(CupertinoIcons.ellipsis, size: 20),
                  items: [
                    GlassMenuItem(
                      title: s.downloadAll,
                      icon: const Icon(CupertinoIcons.arrow_down_to_line),
                      onTap: () => showDialog(
                        context: context,
                        builder: playlistDownloadDialog,
                      ),
                    ),
                    if (local)
                      GlassMenuItem(
                        title: s.syncToCloud,
                        icon: const Icon(CupertinoIcons.cloud_upload),
                        onTap: () => _handleSync(context, tracks),
                      ),
                  ],
                ),
              ],
            ],
          ),
          if (hasTracks && header == null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (liquid) ...[
                  _liquidPlaylistAction(
                    icon: CupertinoIcons.play_fill,
                    label: s.playLabel,
                    emphasized: true,
                    onTap: () => player.playAll(tracks),
                  ),
                  _liquidPlaylistAction(
                    icon: CupertinoIcons.shuffle,
                    label: s.shuffleLabel,
                    onTap: () => player.playAllShuffled(tracks),
                  ),
                ] else ...[
                  ElevatedButton.icon(
                    onPressed: () => player.playAll(tracks),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(s.playLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      player.playAllShuffled(tracks);
                    },
                    icon: const Icon(Icons.shuffle_rounded, size: 18),
                    label: Text(s.shuffleLabel),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.white : Colors.black,
                      side: BorderSide(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: 0.16),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                  ...transferActions,
                ],
              ],
            ),
          ],
          if (allTracks.length > 3) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final option in const [
                ('all', 'All', 'الكل'),
                ('liked', 'Liked', 'المفضلة'),
                ('downloaded', 'Downloaded', 'المنزلة'),
              ])
                ChoiceChip(
                  key: ValueKey('collection-filter-${option.$1}'),
                  label: Text(rtl ? option.$3 : option.$2),
                  selected: _collectionFilter == option.$1,
                  onSelected: (_) =>
                      setState(() => _collectionFilter = option.$1),
                ),
            ]),
          ],
          const SizedBox(height: 14),
          Expanded(
            child: tracks == null
                ? Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.primaryGreen))
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          allTracks.isEmpty
                              ? s.noTracksInPlaylist
                              : (rtl
                                  ? 'لا توجد أغانٍ تطابق هذا التصفية.'
                                  : 'No tracks match this filter.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black45),
                        ),
                      )
                    : SilkyScroll(
                        builder: (context, controller, physics, _) =>
                            ListView.builder(
                          controller: controller,
                          physics: physics,
                          padding: liquid && widget.openLocalPlaylistId == null
                              ? EdgeInsets.only(
                                  bottom:
                                      LiquidGlassTheme.scrollBottomClearance(
                                          context,
                                          base: 4))
                              : null,
                          itemCount: filtered.length +
                              (header == null ? 0 : 1) + (local ? 1 : 0),
                          itemBuilder: (context, position) {
                            if (header != null && position == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: hero(header),
                              );
                            }
                            final offset = position - (header == null ? 0 : 1);
                            if (local && offset == 0) {
                              return Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  PlaylistSelectionButton(tracks: filtered),
                                  PlaylistStatsActions(
                                    title: library.name,
                                    tracks: tracks,
                                    settings: settings,
                                    onOffline: () => _openPlaylistSearch(offline: true),
                                  ),
                                ],
                              );
                            }
                            final index = offset - (local ? 1 : 0);
                            final track = filtered[index];
                            return TrackListTile(
                              track: track,
                              tracks: filtered,
                              index: index,
                              libraryId: library.id,
                              liquidPlaylistRow: liquid,
                              onPlay: () =>
                                  player.playAll(filtered.sublist(index)),
                              // The filter is a view: remove the track's real
                              // position so the stored order stays intact.
                              onRemove: () =>
                                  onRemove(allTracks.indexOf(track)),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _playlistMatches(MusicLibrary library, List<Track> source,
      bool liquid, ValueChanged<int> onRemove) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final player = context.read<AudioPlayerService>();
    final settings = context.read<SettingsService>();
    final query = _playlistQuery.text.trim().toLowerCase();
    final words = query.split(RegExp(r'\s+'));
    final rows = source.indexed.where((entry) {
      final track = entry.$2;
      if (_offlinePlaylist && !_availability.contains(settings, track)) {
        return false;
      }
      if (query.isEmpty) return true;
      final text = [track.title, track.artist, track.albumTitle ?? '']
          .join(' ').toLowerCase();
      return words.every((word) => text.contains(word));
    }).toList();
    if (_playlistSort != _PlaylistSort.original) {
      int seconds(Track track) {
        final value = track.duration ?? 0;
        return value;
      }

      rows.sort((left, right) {
        final a = left.$2;
        final b = right.$2;
        final comparison = switch (_playlistSort) {
          _PlaylistSort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          _PlaylistSort.artist => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
          _PlaylistSort.album => (a.albumTitle ?? '').toLowerCase()
              .compareTo((b.albumTitle ?? '').toLowerCase()),
          _PlaylistSort.duration => seconds(a).compareTo(seconds(b)),
          _PlaylistSort.original => 0,
        };
        return comparison == 0 ? left.$1.compareTo(right.$1) : comparison;
      });
    }
    final matches = rows.map((entry) => entry.$2).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(children: [
        Row(children: [
          BackButton(onPressed: () => setState(() => _searchingPlaylist = false)),
          Expanded(child: TextField(
            controller: _playlistQuery,
            autofocus: !_offlinePlaylist,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: rtl ? 'بحث في القائمة' : 'Search playlist',
              suffixIcon: _playlistQuery.text.isEmpty ? null : IconButton(
                icon: const Icon(Icons.clear_rounded),
                tooltip: rtl ? 'مسح البحث' : 'Clear search',
                onPressed: () => setState(_playlistQuery.clear),
              ),
            ),
          )),
        ]),
        Row(children: [
          Expanded(child: Semantics(
            liveRegion: true,
            child: Text(rtl ? 'عدد الأغاني: ${rows.length}'
                : AppStrings.of(context).nSongs(rows.length)),
          )),
          PlaylistSelectionButton(tracks: matches, compact: true),
          if (!kIsWeb)
            IconButton(
              tooltip: _offlinePlaylist
                  ? (rtl ? 'عرض كل الأغاني' : 'Show all tracks')
                  : (rtl ? 'المتاحة دون إنترنت فقط' : 'Offline only'),
              isSelected: _offlinePlaylist,
              selectedIcon: Icon(Icons.offline_pin_rounded,
                  color: Theme.of(context).colorScheme.primary),
              icon: const Icon(Icons.offline_pin_outlined),
              onPressed: () => setState(() {
                _availability.clear();
                _offlinePlaylist = !_offlinePlaylist;
              }),
            ),
          Flexible(child: PopupMenuButton<_PlaylistSort>(
            tooltip: rtl ? 'ترتيب النتائج' : 'Sort results',
            initialValue: _playlistSort,
            onSelected: (sort) => setState(() => _playlistSort = sort),
            itemBuilder: (_) => [
              for (final sort in _PlaylistSort.values)
                CheckedPopupMenuItem(
                  value: sort,
                  checked: _playlistSort == sort,
                  child: Text(rtl ? sort.arabic : sort.label),
                ),
            ],
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.sort_rounded, size: 20),
                const SizedBox(width: 6),
                Flexible(child: Text(rtl ? _playlistSort.arabic : _playlistSort.label,
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ),
          )),
        ]),
        Expanded(child: matches.isEmpty
            ? Center(child: Text(_offlinePlaylist
                ? (rtl ? 'لا توجد أغانٍ مطابقة متاحة دون إنترنت'
                    : 'No matching tracks available offline')
                : (rtl ? 'لا توجد نتائج' : 'No matching songs')))
            : ListView.builder(
                key: ValueKey((query, _playlistSort, _offlinePlaylist)),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: liquid && widget.openLocalPlaylistId == null
                    ? EdgeInsets.only(bottom: LiquidGlassTheme.scrollBottomClearance(
                        context, base: 4))
                    : null,
                itemCount: matches.length,
                itemBuilder: (_, index) => TrackListTile(
                  track: matches[index],
                  tracks: matches,
                  index: index,
                  libraryId: library.id,
                  liquidPlaylistRow: liquid,
                  onPlay: () => player.playAll(matches, startIndex: index),
                  onRemove: () => onRemove(rows[index].$1),
                ),
              )),
      ]),
    );
  }

  Widget _liquidPlaylistAction({
    required IconData icon,
    required VoidCallback onTap,
    String? label,
    String? tooltip,
    bool emphasized = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final button = GlassButton.custom(
      onTap: onTap,
      style: GlassButtonStyle.filled,
      shape: const LiquidRoundedSuperellipse(borderRadius: 20),
      width: label == null ? 40 : null,
      height: 40,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 13),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 17,
                color: emphasized ? scheme.primary : scheme.onSurface),
            if (label != null) ...[
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 14,
                    fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                  )),
            ],
          ],
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  // ========== DIALOGS ==========

  void _showCreateLibraryDialog({required bool isLocal}) {
    final controller = TextEditingController();
    final s = AppStrings.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) {
        Future<void> submit() async {
          final name = controller.text.trim();
          if (name.isEmpty) return;
          if (isLocal) {
            await context.read<LocalLibraryService>().createLibrary(name);
            if (mounted) Navigator.pop(dialogContext);
          } else {
            final ok = await context.read<AddonService>().createLibrary(name);
            if (mounted) {
              Navigator.pop(dialogContext);
              if (ok) {
                _loadAddonLibraries();
              } else {
                AppToast.show(
                  context,
                  s.createCloudLibError,
                  isError: true,
                );
              }
            }
          }
        }

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.add_box, color: AppTheme.primaryGreen),
              const SizedBox(width: 10),
              Text(isLocal ? s.newLocalPlaylist : s.newCloudPlaylist),
            ],
          ),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: s.libraryNameLabel),
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(s.cancel),
            ),
            ElevatedButton(
              onPressed: submit,
              child: Text(s.createLabel),
            ),
          ],
        );
      },
    );
  }

  Future<void> _duplicatePlaylist(MusicLibrary lib) async {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final s = AppStrings.of(context);
    final label = ar ? 'نسخ قائمة التشغيل' : 'Duplicate playlist';
    var name = ar ? 'نسخة من ${lib.name}' : '${lib.name} (copy)';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) {
          void submit() {
            if (name.trim().isNotEmpty) Navigator.pop(dialogContext, name.trim());
          }

          return AlertDialog(
            scrollable: true,
            title: Text(label),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(ar
                  ? 'ستظهر النسخة في قوائم التشغيل المحلية بدون تكرار ملفات الصوت.'
                  : 'The copy appears in Local Playlists and uses the same audio files.'),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: name,
                decoration: InputDecoration(labelText: s.libraryNameLabel),
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (value) => refresh(() => name = value),
                onFieldSubmitted: (_) => submit(),
              ),
            ]),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: name.trim().isEmpty ? null : submit,
                child: Text(ar ? 'نسخ' : 'Duplicate'),
              ),
            ],
          );
        },
      ),
    );
    if (result == null || !mounted) return;
    MusicLibrary? copy;
    try {
      copy = await context.read<LocalLibraryService>().duplicateLibrary(lib.id, result);
    } catch (_) {
      // Storage failures and missing source playlists share a safe message.
    }
    if (!mounted) return;
    if (copy == null) {
      AppToast.show(context, ar ? 'تعذر نسخ القائمة' : 'Could not duplicate playlist',
          isError: true);
      return;
    }
    AppToast.show(context, ar ? 'تم إنشاء ${copy.name}' : 'Created ${copy.name}');
  }

  void _showEditLibraryDialog(MusicLibrary lib, bool isLocal) {
    final controller = TextEditingController(text: lib.name);
    final s = AppStrings.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) {
        Future<void> submit() async {
          final name = controller.text.trim();
          if (name.isEmpty) return;
          if (isLocal) {
            await context
                .read<LocalLibraryService>()
                .updateLibrary(lib.id, name);
          } else {
            await context
                .read<AddonService>()
                .updateLibrary(lib.id, name: name);
          }
          if (mounted) {
            Navigator.pop(dialogContext);
            if (!isLocal) _loadAddonLibraries();
          }
        }

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.edit, color: AppTheme.primaryGreen),
              const SizedBox(width: 10),
              Text(s.editLibrary),
            ],
          ),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: s.libraryNameLabel),
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(s.cancel),
            ),
            ElevatedButton(
              onPressed: submit,
              child: Text(s.saveLabel),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteLibrary(MusicLibrary lib, bool isLocal) {
    final s = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.deleteLibraryTitle),
        content: Text(s.deleteLibraryConfirm(lib.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (isLocal) {
                await context.read<LocalLibraryService>().deleteLibrary(lib.id);
              } else {
                await context.read<AddonService>().deleteLibrary(lib.id);
              }
              if (mounted) {
                Navigator.pop(dialogContext);
                if (!isLocal) _loadAddonLibraries();
              }
            },
            child: Text(s.deleteLabel),
          ),
        ],
      ),
    );
  }

  void _removeTrackFromLibrary(int index) async {
    final original = _libraryTracks!;
    final track = original[index];
    final s = AppStrings.of(context);
    bool success = false;

    if (_isLocalSelected) {
      final localService = context.read<LocalLibraryService>();
      success = await localService.removeTrackFromLibrary(
          _selectedLibrary!.id, track.id);
    } else {
      final addonService = context.read<AddonService>();
      success = await addonService.removeTrackFromLibrary(
          _selectedLibrary!.id, track.id);
    }

    if (success && mounted && identical(original, _libraryTracks)) {
      setState(() {
        original.removeWhere((item) => item.id == track.id);
        if (original.isEmpty) _searchingPlaylist = false;
      });
      AppToast.show(context, s.removedFromLibrary(track.title));
    }
  }

  Future<void> _handleSync(BuildContext context, List<Track> tracks) async {
    final addonService = context.read<AddonService>();
    final s = AppStrings.of(context);

    if (!addonService.supportsLibrary) {
      AppToast.show(context, s.noCloudSyncAddon, isError: true);
      return;
    }

    if (!context.mounted) return;
    AppToast.show(context, s.startingSync);

    // Get libraries from addon
    final libraries = await addonService.getLibraries();

    if (!context.mounted) return;

    if (libraries.isEmpty) {
      // Create a default "My Library" library if none exists
      final success = await addonService.createLibrary('My Library');
      if (success) {
        final newLibs = await addonService.getLibraries();
        if (newLibs.isNotEmpty) {
          await _performSync(context, newLibs.first.id, tracks);
        }
      } else {
        AppToast.show(context, s.failedCreateCloudLib, isError: true);
      }
    } else {
      // Sync to the first library found
      await _performSync(context, libraries.first.id, tracks);
    }
  }

  Future<void> _performSync(
      BuildContext context, String libraryId, List<Track> tracks) async {
    final addonService = context.read<AddonService>();
    final s = AppStrings.of(context);
    final success = await addonService.addTracksToLibrary(libraryId, tracks);

    if (context.mounted) {
      AppToast.show(
        context,
        success ? s.syncSuccessful : s.syncFailed,
        isError: !success,
      );
    }
  }
}

class _LibrarySectionItem {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accent;

  const _LibrarySectionItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accent,
  });
}
