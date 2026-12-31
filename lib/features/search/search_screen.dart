import 'artist_follows.dart';
import 'dart:async';

import '../../core/services/imported_lyrics.dart';
import '../../core/services/local_library_service.dart';
import 'local_match.dart';
import 'local_mixes.dart';
import 'search_layout.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/aurora_icons.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/mornye_theme.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/models/models.dart';
import '../../core/models/addon_models.dart';
import '../shared/track_menu.dart';
import '../import/playlist_import_dialog.dart';
import '../../core/services/history_service.dart';
import 'package:silky_scroll/silky_scroll.dart';
import '../shared/addon_detail_screen.dart';
import '../shared/horizontal_scroll_wrapper.dart';

enum _Scope { all, library, downloads, lyrics, provider }

/// Search Screen - searches active addon and displays unified results
class SearchScreen extends StatefulWidget {
  final Function(int)? onNavigate;
  const SearchScreen({super.key, this.onNavigate});

  @override
  State<SearchScreen> createState() => SearchScreenState();
}

class SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  AddonSearchResult? _results;
  bool _isLoading = false;
  bool _failed = false;
  bool _private = false;
  int _generation = 0;
  Timer? _typing;
  _Scope _scope = _Scope.all;
  List<Track> _local = const [];

  void _changed(String raw) {
    setState(_invalidate);
    final query = raw.trim();
    if (query.isEmpty || _scope == _Scope.provider) return;
    // Never transmit unfinished text. Only an explicit submission searches
    // the active provider or records history, including on the All tab.
    _typing = Timer(const Duration(milliseconds: 270), () {
      if (mounted && query == _searchController.text.trim()) {
        _run(query, submit: false);
      }
    });
  }

  Iterable<Track> _localSource() sync* {
    if (_scope == _Scope.all || _scope == _Scope.lyrics || _scope == _Scope.downloads) {
      yield* context.read<SettingsService>().getAvailableDownloadedTracks();
    }
    if (_scope == _Scope.all || _scope == _Scope.lyrics || _scope == _Scope.library) {
      final library = context.read<LocalLibraryService>();
      yield* library.getFavourites();
      for (final list in library.getLibraries()) {
        yield* library.getLibraryTracks(list.id);
      }
    }
  }

  // Strip timing and LRC metadata directly. Expanding repeated timestamps
  // into playback lines could multiply a long verse many times.
  static final _lineTags = RegExp(
    r'\[(?:\d+:\d+\.?\d*|(?:ar|al|ti|au|by|offset|length|re|ve):[^\]\r\n]*)\]',
    caseSensitive: false,
  );
  static final _wordTags = RegExp(r'<\d+:\d+\.?\d*>');

  Future<void> _searchLyrics(String raw, int request) async {
    setState(() {
      _isLoading = true;
      _results = AddonSearchResult();
    });
    final matches = <Track>[];
    var failed = false;
    try {
      final phrase = LocalMatch.normalize(raw);
      if (phrase.isNotEmpty) {
        final player = context.read<AudioPlayerService>();
        final current = player.currentTrack;
        // Snapshot before yielding. The queue may change during a search.
        final candidates = [
          if (current != null) current,
          ...player.queue,
          if (!_private && !context.read<SettingsService>().privateListening)
            ...context.read<HistoryService>().recentlyPlayed,
          ..._localSource(),
        ];
        final seen = <(String?, String)>{};
        final budget = Stopwatch()..start();
        for (final track in candidates) {
          if (budget.elapsedMilliseconds >= 5) {
            await Future<void>.delayed(Duration.zero);
            if (!mounted || request != _generation) return;
            budget.reset();
          }
          // Use the same identity as the import store, even for tracks
          // that share a provider's remote ID across local copies.
          if (!seen.add((track.addonId, track.id))) continue;
          final source = await ImportedLyrics.read(track);
          if (!mounted || request != _generation) return;
          if (source == null) continue;
          final text = source.replaceAll(_lineTags, ' ').replaceAll(_wordTags, '');
          if (LocalMatch.normalize(text).contains(phrase)) matches.add(track);
        }
      }
    } catch (_) {
      failed = true;
    }
    if (!mounted || request != _generation) return;
    setState(() {
      _local = LocalMatch.merge(matches);
      _failed = failed;
      _isLoading = false;
    });
  }

  void _invalidate() {
    _typing?.cancel();
    _generation++;
    _searchFilter = 'all';
    _local = const [];
    _results = null;
    _isLoading = false;
    _failed = false;
  }

  void _clearQuery() {
    _searchController.clear();
    setState(_invalidate);
  }
  String _searchFilter = 'all';

  @override
  void dispose() {
    _typing?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void focusSearch() {
    _focusNode.requestFocus();
  }

  Future<void> _search(String raw) => _run(raw.trim(), submit: true);

  Future<void> _run(String query, {required bool submit}) async {
    if (query.isEmpty) {
      _clearQuery();
      return;
    }
    _invalidate();
    final request = _generation;
    // Never pass a lyric phrase to an addon or the search history.
    if (_scope == _Scope.lyrics) {
      await _searchLyrics(query, request);
      return;
    }
    final service = context.read<AddonService>();
    final provider = service.activeAddonId;
    final remote = submit && provider != null &&
        (_scope == _Scope.all || _scope == _Scope.provider);
    if (submit && !_private && !context.read<SettingsService>().privateListening) {
      context.read<HistoryService>().addSearch(query);
    }
    var localError = false;
    try {
      _local = LocalMatch.rank(query, _localSource());
    } catch (_) {
      localError = true;
    }
    setState(() {
      _results = AddonSearchResult();
      _isLoading = remote;
      _failed = localError;
    });
    if (!remote) return;
    AddonSearchResult? results;
    try {
      results = await service.search(query, addonId: provider);
    } catch (_) {
      // Retain local matches on provider failure.
    }
    if (!mounted || request != _generation) return;
    setState(() {
      _isLoading = false;
      if (service.activeAddonId != provider) return;
      _failed = localError || results == null;
      _results = results ?? AddonSearchResult();
    });
  }

  Widget _sources() {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        if (!_private && _scope != _Scope.lyrics)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ActionChip(
              avatar: const Icon(Icons.auto_awesome, size: 18),
              label: Text(ar ? 'خلطات محلية' : 'Local mixes'),
              onPressed: () {
                _focusNode.unfocus();
                showLocalMixes(context);
              },
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: ActionChip(
            avatar: const Icon(Icons.people_outline, size: 18),
            label: Text(ar ? 'الفنانون المتابَعون' : 'Followed artists'),
            onPressed: () {
              _focusNode.unfocus();
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const FollowedArtistsPage(),
              ));
            },
          ),
        ),
        for (final source in _Scope.values)
            Padding(padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(switch (source) {
                  _Scope.all => ar ? 'الكل' : 'All sources',
                  _Scope.library => ar ? 'المكتبة' : 'Library',
                  _Scope.downloads => ar ? 'التنزيلات' : 'Downloads',
                  _Scope.lyrics => ar ? 'الكلمات المستوردة' : 'Imported lyrics',
                  _Scope.provider => ar ? 'المصدر' : 'Provider',
                }),
                selected: _scope == source,
                onSelected: (_) {
                  if (source == _scope) return;
                  if (_scope == _Scope.lyrics) _searchController.clear();
                  _scope = source;
                  _changed(_searchController.text);
                  if (source == _Scope.provider) _focusNode.requestFocus();
                },
              )),
      ]),
    );
  }

  Track _mapToAddonTrack(AddonTrack at) {
    return Track(
      id: at.id,
      title: at.title,
      artist: at.artist,
      albumTitle: at.album,
      albumCover: at.artworkURL,
      duration: at.duration,
      addonId: at.addonId,
      addonTrackId: at.id,
      streamURL: at.streamURL,
      infoText: at.infoText,
      isPodcast: at.isPodcast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final addonService = context.watch<AddonService>();
    final isDark = settings.isDarkMode;

    final topInset = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        topInset > 14 ? topInset + 6 : 20,
        20,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: Icon(switch (settings.uiStyle) {
                      AppUiStyle.aurora => Broken.arrow_left_2,
                      AppUiStyle.mornye || AppUiStyle.liquid || AppUiStyle.softTouch => CupertinoIcons.back,
                      AppUiStyle.nightGlow || AppUiStyle.outlinePop || AppUiStyle.beatboss || AppUiStyle.monolith ||
                      AppUiStyle.retroAnalog || AppUiStyle.cyberpunk || AppUiStyle.amoledBlack ||
                      AppUiStyle.monochrome || AppUiStyle.soft3d => Icons.arrow_back,
                    }),
                    color: isDark ? Colors.white : Colors.black,
                    onPressed: () => widget.onNavigate?.call(0),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    settings.uiStyle == AppUiStyle.monolith
                        ? AppStrings.of(context).search.toUpperCase()
                        : AppStrings.of(context).search,
                    style: TextStyle(
                      fontFamily: settings.uiStyle == AppUiStyle.mornye
                          ? 'Google Sans Flex'
                          : settings.uiStyle == AppUiStyle.monolith
                              ? 'LexendDeca'
                              : null,
                      color: isDark ? Colors.white : Colors.black,
                      fontSize:
                          settings.uiStyle == AppUiStyle.mornye ? 32 : 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: settings.uiStyle == AppUiStyle.mornye
                          ? -0.6
                          : (settings.uiStyle == AppUiStyle.monolith ? 1.4 : 0),
                    ),
                  ),
                ],
              ),
              if (settings.uiStyle == AppUiStyle.liquid)
                GlassButton.custom(
                  onTap: () => PlaylistImportDialog.show(context),
                  style: GlassButtonStyle.prominent,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 19),
                  height: 38,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.plus_circle, size: 17),
                        const SizedBox(width: 6),
                        Text(
                          AppStrings.of(context).importLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                )
              else if (settings.uiStyle == AppUiStyle.aurora)
                FilledButton.tonalIcon(
                  onPressed: () => PlaylistImportDialog.show(context),
                  icon: const Icon(Broken.music_playlist, size: 18),
                  label: Text(AppStrings.of(context).importLabel),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => PlaylistImportDialog.show(context),
                  icon: Icon(
                    settings.uiStyle == AppUiStyle.mornye
                        ? CupertinoIcons.plus_circle
                        : Icons.playlist_add,
                    color: settings.uiStyle == AppUiStyle.mornye
                        ? Colors.white
                        : Colors.black,
                  ),
                  label: Text(AppStrings.of(context).importLabel.toUpperCase(),
                      style: TextStyle(
                          color: settings.uiStyle == AppUiStyle.mornye
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: settings.uiStyle == AppUiStyle.mornye
                        ? Theme.of(context).colorScheme.primary
                        : AppTheme.primaryGreen,
                    foregroundColor: settings.uiStyle == AppUiStyle.mornye
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),
          
          Row(children: [
            if (addonService.activeAddon != null)
              Flexible(child: _buildAddonSelector(context, addonService, isDark))
            else
              const Spacer(),
            IconButton(
              key: const Key('search-layout'),
              tooltip: Localizations.localeOf(context).languageCode == 'ar'
                  ? 'تصميم نتائج البحث' : 'Search result layout',
              icon: const Icon(Icons.view_quilt_outlined),
              onPressed: () async {
                _focusNode.unfocus();
                final style = settings.uiStyle;
                final picked = await pickSearchLayout(
                  context,
                  SearchLayout.from(settings.searchLayout),
                  LocalMatch.merge([
                    ..._local,
                    if (_results != null) ..._results!.tracks.map(_mapToAddonTrack),
                  ]),
                  wideClassic: style == AppUiStyle.aurora,
                );
                if (!mounted || picked == null || settings.uiStyle != style) return;
                settings.setSearchLayout(picked.name);
              },
            ),
            if (_scope != _Scope.lyrics)
            IconButton(
              key: const Key('private-search'),
              tooltip: Localizations.localeOf(context).languageCode == 'ar'
                  ? 'عدم حفظ البحث محليًا. يستلم المصدر عبارة البحث.'
                  : 'Skip local history. The provider still receives searches.',
              isSelected: _private,
              icon: const Icon(Icons.history),
              selectedIcon: const Icon(Icons.history_toggle_off),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _private = !_private;
                  _invalidate();
                });
              },
            ),
          ]),

          const SizedBox(height: 12),

          if (settings.uiStyle == AppUiStyle.liquid)
            GlassSearchBar(
              surfaceStyle: GlassSurfaceStyle.solid,
              controller: _searchController,
              focusNode: _focusNode,
              autofocus: true,
              placeholder: AppStrings.of(context).searchHint,
              onChanged: _changed,
              onSubmitted: _search,
              onCancel: _clearQuery,
            )
          else
            TextField(
            controller: _searchController,
            focusNode: _focusNode,
            autofocus: true,
            decoration: InputDecoration(
              hintText: AppStrings.of(context).searchHint,
              filled: settings.uiStyle != AppUiStyle.beatboss,
              fillColor: settings.uiStyle == AppUiStyle.mornye
                  ? MornyeTheme.controlFill(isDark)
                  : settings.uiStyle == AppUiStyle.aurora
                      ? Theme.of(context).colorScheme.surfaceContainerHigh
                      : settings.uiStyle == AppUiStyle.monolith
                          ? (isDark ? const Color(0xFF0A0A0A) : Colors.white)
                          : null,
              border: settings.uiStyle == AppUiStyle.beatboss
                  ? null
                  : OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        switch (settings.uiStyle) {
                          AppUiStyle.monolith => 0.0,
                          AppUiStyle.aurora => 24.0,
                          AppUiStyle.liquid => 16.0,
                          AppUiStyle.retroAnalog => 6.0,
                          AppUiStyle.cyberpunk => 2.0,
                          AppUiStyle.amoledBlack => 12.0,
                          AppUiStyle.monochrome => 8.0,
                          AppUiStyle.softTouch => 18.0,
                          AppUiStyle.soft3d => 16.0,
                          AppUiStyle.mornye || AppUiStyle.nightGlow || AppUiStyle.outlinePop || AppUiStyle.beatboss => 12.0,
                        },
                      ),
                      borderSide: settings.uiStyle == AppUiStyle.monolith
                          ? BorderSide(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFD0D0D0),
                            )
                          : BorderSide.none,
                    ),
              prefixIcon: Icon(switch (settings.uiStyle) {
                AppUiStyle.aurora => Broken.search_normal_1,
                AppUiStyle.mornye || AppUiStyle.liquid || AppUiStyle.softTouch => CupertinoIcons.search,
                AppUiStyle.nightGlow || AppUiStyle.outlinePop || AppUiStyle.beatboss || AppUiStyle.monolith ||
                AppUiStyle.retroAnalog || AppUiStyle.cyberpunk || AppUiStyle.amoledBlack ||
                AppUiStyle.monochrome || AppUiStyle.soft3d => Icons.search,
              }),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(settings.uiStyle == AppUiStyle.mornye
                          ? CupertinoIcons.clear_circled_solid
                          : Icons.clear),
                      onPressed: _clearQuery,
                    )
                  : null,
            ),
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            onChanged: _changed,
          ),

          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _sources()),
            if (addonService.activeAddonId != null &&
                (_scope == _Scope.provider || _scope == _Scope.all) &&
                _searchController.text.trim().isNotEmpty)
              IconButton(
                tooltip: Localizations.localeOf(context).languageCode == 'ar'
                    ? 'البحث عبر المصدر' : 'Search provider',
                onPressed: _isLoading ? null : () => _search(_searchController.text),
                icon: const Icon(Icons.travel_explore),
              ),
          ]),
          if (_isLoading && _local.isNotEmpty) const LinearProgressIndicator(),
          if (_failed && (_local.isNotEmpty || _results?.isEmpty == false))
            TextButton.icon(
              onPressed: () => _search(_searchController.text),
              icon: const Icon(Icons.refresh),
              label: Text(Localizations.localeOf(context).languageCode == 'ar'
                  ? 'تعذّر تحميل بعض النتائج. أعد المحاولة' : 'Some results unavailable. Retry'),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: _buildResults(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildAddonSelector(BuildContext context, AddonService addonService, bool isDark) {
    final active = addonService.activeAddon!;
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final isMonolith = uiStyle == AppUiStyle.monolith;
    if (uiStyle == AppUiStyle.liquid) {
      return GlassButton.custom(
        surfaceStyle: GlassSurfaceStyle.solid,
        shape: const LiquidRoundedSuperellipse(borderRadius: 17),
        onTap: () => _showAddonPicker(context, addonService),
        height: 34,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.cube_box,
                  size: 15, color: isDark ? Colors.white70 : Colors.black87),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  AppStrings.of(context).searchingVia(active.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(CupertinoIcons.chevron_down,
                  size: 13, color: isDark ? Colors.white70 : Colors.black87),
            ],
          ),
        ),
      );
    }
    final radius = isMonolith ? 0.0 : 16.0;
    return InkWell(
      onTap: () => _showAddonPicker(context, addonService),
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isMonolith
              ? (isDark ? const Color(0xFF0A0A0A) : Colors.white)
              : (isDark ? Colors.white10 : Colors.black12),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: isMonolith
                ? (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFD0D0D0))
                : AppTheme.primaryGreen.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active.icon != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.network(
                  active.icon!, 
                  width: 16, 
                  height: 16, 
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.extension, 
                    size: 16, 
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ] else ...[
              Icon(Icons.extension, size: 16, color: isDark ? Colors.white70 : Colors.black87),
              const SizedBox(width: 8),
            ],
            Flexible(
                child: Text(
                  AppStrings.of(context).searchingVia(active.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 18, color: isDark ? Colors.white70 : Colors.black87),
          ],
        ),
      ),
    );
  }

  void _showAddonPicker(BuildContext context, AddonService addonService) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final searchAddons = addonService.installedAddons
            .where((a) => a.supportsSearch && addonService.isAddonEnabled(a.id))
            .toList();
        return ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(
              0, 8, 0, 8 + MediaQuery.of(context).viewPadding.bottom),
          itemCount: searchAddons.length,
          itemBuilder: (context, index) {
            final addon = searchAddons[index];
            return ListTile(
              leading: addon.icon != null
                  ? (addon.icon!.startsWith('assets/')
                      ? Image.asset(addon.icon!, width: 24, height: 24)
                      : Image.network(
                          addon.icon!,
                          width: 24,
                          height: 24,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.extension),
                        ))
                  : const Icon(Icons.extension),
              title: Text(addonService.displayNameFor(addon)),
              trailing: addonService.activeAddonId == addon.id
                  ? Icon(Icons.check, color: AppTheme.primaryGreen)
                  : null,
              onTap: () {
                addonService.setActiveAddon(addon.id);
                Navigator.pop(context);
                // A provider change is not consent to send a local draft.
                _changed(_searchController.text);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildResults(bool isDark) {
    if (_isLoading && _local.isEmpty) {
      return Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen));
    }

    final addonService = context.watch<AddonService>();
    if (addonService.activeAddonId == null && _scope == _Scope.provider) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.extension_off, size: 80, color: isDark ? Colors.white24 : Colors.black26),
            const SizedBox(height: 20),
            Text(
              AppStrings.of(context).noActiveSearchProvider,
              style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.of(context).selectOrInstallAddon,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                if (widget.onNavigate != null) {
                  widget.onNavigate!(4); // Index 4 is Addons
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Go to Addons tab to enable a search provider')),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: Text(AppStrings.of(context).installAddonPrompt),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.black,
              ),
            ),
          ],
        ),
      );
    }

    if (_failed && _local.isEmpty && _results?.isEmpty != false) {
      return Center(
        child: TextButton.icon(
          onPressed: () => _search(_searchController.text),
          icon: const Icon(Icons.refresh),
          label: Text(Localizations.localeOf(context).languageCode == 'ar'
              ? 'تعذّر البحث. حاول مرة أخرى'
              : 'Search failed. Try again'),
        ),
      );
    }

    if (_scope == _Scope.lyrics && _results == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(
            Localizations.localeOf(context).languageCode == 'ar'
                ? 'ابحث بعبارة من كلمات LRC أو TXT المستوردة لأغاني المكتبة والتنزيلات وقائمة التشغيل الحالية وآخر الأغاني. لا تُحفظ العبارة في السجل ولا تُرسل إلى أي مصدر.'
                : 'Search imported LRC or TXT for songs in your library, downloads, queue and recent plays. Phrases stay out of search history and are never sent to providers.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_results == null) {
      final history = context.watch<HistoryService>();
      final recents = _private || context.read<SettingsService>().privateListening
          ? const <String>[] : history.recentSearches;

      if (recents.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search, size: 80, color: isDark ? Colors.white24 : Colors.black26),
              const SizedBox(height: 20),
              Text(
                AppStrings.of(context).searchForFavouriteMusic,
                style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 16),
              ),
            ],
          ),
        );
      } else {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.of(context).recentSearches,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => history.clearSearchHistory(),
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: context.read<SettingsService>().uiStyle == AppUiStyle.liquid
                  ? ListView(
                      padding: EdgeInsets.only(
                        bottom: LiquidGlassTheme.scrollBottomClearance(context,
                            base: 16),
                      ),
                      children: [
                        RepaintBoundary(
                          child: GlassGroupedSection(
                            surfaceStyle: GlassSurfaceStyle.solid,
                            margin: EdgeInsets.zero,
                            children: [
                              for (final term in recents)
                                GlassListTile(
                                  leading: const Icon(CupertinoIcons.clock),
                                title: Text(term),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        CupertinoIcons.arrow_up_left,
                                        size: 16,
                                        color: isDark
                                            ? Colors.white38
                                            : Colors.black38,
                                      ),
                                      onPressed: () =>
                                          _searchController.text = term,
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        CupertinoIcons.xmark,
                                        size: 15,
                                        color: isDark
                                            ? Colors.white38
                                            : Colors.black38,
                                      ),
                                      onPressed: () =>
                                          history.removeSearch(term),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  _searchController.text = term;
                                  _search(term);
                                },
                              ),
                          ],
                        ),
                        ),
                      ],
                    )
                  : ListView.builder(
                itemCount: recents.length,
                itemBuilder: (context, index) {
                  final term = recents[index];
                  return Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.history, color: isDark ? Colors.white54 : Colors.black45),
                      title: Text(term, style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
                      onTap: () {
                        _searchController.text = term;
                        _search(term);
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              icon: Icon(Icons.north_west, size: 16, color: isDark ? Colors.white30 : Colors.black26),
                              onPressed: () { _searchController.text = term; }),
                          IconButton(
                              icon: Icon(Icons.close_rounded, size: 17, color: isDark ? Colors.white30 : Colors.black26),
                              onPressed: () => history.removeSearch(term)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }
    }

    if (_results!.isEmpty && _local.isEmpty) {
      return Center(
        child: Text(AppStrings.of(context).noResultsFound, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45)),
      );
    }

    // Map AddonTrack to Track for the player queue
    final allMappedTracks = LocalMatch.merge([
      ..._local, ..._results!.tracks.map(_mapToAddonTrack),
    ]);
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);

    if (uiStyle == AppUiStyle.aurora) {
      return _buildAuroraSearchResults(isDark, allMappedTracks);
    }
    if (uiStyle == AppUiStyle.mornye || uiStyle == AppUiStyle.liquid) {
      return _buildMornyeSearchResults(isDark, allMappedTracks);
    }

    final layout = SearchLayout.from(context.read<SettingsService>().searchLayout);
    final firstCount = layout == SearchLayout.grid ? 4 : 3;
    final topTracks = allMappedTracks.take(firstCount).toList();
    final moreCount = allMappedTracks.length - topTracks.length;

    return SilkyScroll(
      builder: (context, controller, physics, _) => CustomScrollView(
        controller: controller,
        physics: physics,
        slivers: [
        // 1. Top Results (First 3 Tracks)
        if (topTracks.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(AppStrings.of(context).topResults, style: _sectionStyle(isDark)),
            ),
          ),
          SearchTrackSliver(
            layout: layout,
            tracks: allMappedTracks,
            count: topTracks.length,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 25)),
        ],

        if (_results!.artists.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: HorizontalScrollWrapper(
              title: AppStrings.of(context).artists,
              titleStyle: _sectionStyle(isDark),
              listHeight: 160 + MediaQuery.textScalerOf(context).scale(22),
              itemWidth: 100, // Artists have 100 width
              itemSpacing: 15,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _results!.artists.length,
                itemBuilder: (context, index) {
                  final artist = _results!.artists[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: AddonArtistCard(artist: artist, isDark: isDark),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 25)),
        ],

        if (_results!.albums.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: HorizontalScrollWrapper(
              title: AppStrings.of(context).albums,
              titleStyle: _sectionStyle(isDark),
              listHeight: 210,
              itemWidth: 140, // Albums have 140 width
              itemSpacing: 15,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _results!.albums.length,
                itemBuilder: (context, index) {
                  final album = _results!.albums[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: AddonAlbumCard(album: album, isDark: isDark),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 25)),
        ],

        if (_results!.playlists.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: HorizontalScrollWrapper(
              title: AppStrings.of(context).playlists,
              titleStyle: _sectionStyle(isDark),
              listHeight: 210,
              itemWidth: 140, // Playlists have 140 width
              itemSpacing: 15,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _results!.playlists.length,
                itemBuilder: (context, index) {
                  final playlist = _results!.playlists[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: AddonPlaylistCard(playlist: playlist, isDark: isDark),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 25)),
        ],

        if (_results!.podcasts.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: HorizontalScrollWrapper(
              title: AppStrings.of(context).podcasts,
              titleStyle: _sectionStyle(isDark),
              listHeight: 210,
              itemWidth: 140,
              itemSpacing: 15,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _results!.podcasts.length,
                itemBuilder: (context, index) {
                  final podcast = _results!.podcasts[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: AddonPlaylistCard(playlist: podcast, isDark: isDark),
                  );
                },
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 25)),
        ],

        // 5. More Tracks
        if (moreCount > 0) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(AppStrings.of(context).moreTracks, style: _sectionStyle(isDark)),
            ),
          ),
          SearchTrackSliver(
            layout: layout,
            tracks: allMappedTracks,
            start: topTracks.length,
            count: moreCount,
          ),
        ],
        if (context.read<SettingsService>().uiStyle == AppUiStyle.liquid)
          SliverToBoxAdapter(
            child: SizedBox(
              height: LiquidGlassTheme.scrollBottomClearance(context),
            ),
          ),
      ],
      ),
    );
  }

  Widget _buildSearchFilterBar(bool isDark, {required bool isAurora}) {
    final scheme = Theme.of(context).colorScheme;
    final isLiquid =
        context.read<SettingsService>().uiStyle == AppUiStyle.liquid;
    final filters = [
      ('all', 'All'),
      if (_local.isNotEmpty || _results!.tracks.isNotEmpty) ('tracks', isAurora ? 'Tracks' : 'Songs'),
      if (_results!.artists.isNotEmpty) ('artists', 'Artists'),
      if (_results!.albums.isNotEmpty) ('albums', 'Albums'),
      if (_results!.playlists.isNotEmpty) ('playlists', 'Playlists'),
    ];
    if (isLiquid) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            for (final (id, label) in filters) ...[
              GlassToggle.button(
                value: _searchFilter == id,
                onChanged: (_) => setState(() => _searchFilter = id),
                label: label,
                surfaceStyle: GlassSurfaceStyle.solid,
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          for (final (id, label) in filters) ...[
            GestureDetector(
              onTap: () => setState(() => _searchFilter = id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: _searchFilter == id
                      ? (isAurora
                          ? scheme.primaryContainer
                          : scheme.primary.withValues(alpha: 0.18))
                      : (isAurora
                          ? scheme.surfaceContainerHigh
                          : MornyeTheme.controlFill(isDark)),
                  borderRadius: BorderRadius.circular(isAurora ? 16 : 20),
                  border: isAurora
                      ? null
                      : Border.all(
                          color: _searchFilter == id
                              ? scheme.primary.withValues(alpha: 0.6)
                              : MornyeTheme.hairlineBorder(isDark),
                          width: 0.6,
                        ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: _searchFilter == id
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: _searchFilter == id
                        ? (isAurora ? scheme.onPrimaryContainer : scheme.primary)
                        : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildAuroraSearchResults(bool isDark, List<Track> allMappedTracks) {
    final scheme = Theme.of(context).colorScheme;
    final player = context.read<AudioPlayerService>();
    final showTracks = _searchFilter == 'all' || _searchFilter == 'tracks';
    final showArtists = _searchFilter == 'all' || _searchFilter == 'artists';
    final showAlbums = _searchFilter == 'all' || _searchFilter == 'albums';
    final showPlaylists =
        _searchFilter == 'all' || _searchFilter == 'playlists';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchFilterBar(isDark, isAurora: true),
        Expanded(
          child: SilkyScroll(
            builder: (context, controller, physics, _) => CustomScrollView(
              controller: controller,
              physics: physics,
              slivers: [
                if (showTracks && allMappedTracks.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(Broken.music, size: 20, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(AppStrings.of(context).topResults,
                              style: _sectionStyle(isDark)),
                        ],
                      ),
                    ),
                  ),
                  SearchTrackSliver(
                    layout: SearchLayout.from(context.read<SettingsService>().searchLayout),
                    tracks: allMappedTracks,
                    wideClassic: true,
                    count: _searchFilter == 'tracks'
                        ? allMappedTracks.length : allMappedTracks.take(6).length,
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
                if (showArtists && _results!.artists.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).artists,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 160 + MediaQuery.textScalerOf(context).scale(22),
                      itemWidth: 100,
                      itemSpacing: 15,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.artists.length,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(right: 15),
                          child: AddonArtistCard(
                              artist: _results!.artists[i], isDark: isDark),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
                if (showAlbums && _results!.albums.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).albums,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 215,
                      itemWidth: 144,
                      itemSpacing: 14,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.albums.length,
                        itemBuilder: (context, i) => AddonAlbumCard(
                            album: _results!.albums[i], isDark: isDark),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
                if (showPlaylists && _results!.playlists.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).playlists,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 215,
                      itemWidth: 144,
                      itemSpacing: 14,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.playlists.length,
                        itemBuilder: (context, i) => AddonPlaylistCard(
                            playlist: _results!.playlists[i], isDark: isDark),
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: context.read<SettingsService>().uiStyle ==
                            AppUiStyle.liquid
                        ? LiquidGlassTheme.scrollBottomClearance(context)
                        : 24,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMornyeSearchResults(bool isDark, List<Track> allMappedTracks) {
    final showTracks = _searchFilter == 'all' || _searchFilter == 'tracks';
    final showArtists = _searchFilter == 'all' || _searchFilter == 'artists';
    final showAlbums = _searchFilter == 'all' || _searchFilter == 'albums';
    final showPlaylists =
        _searchFilter == 'all' || _searchFilter == 'playlists';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchFilterBar(isDark, isAurora: false),
        Expanded(
          child: SilkyScroll(
            builder: (context, controller, physics, _) => CustomScrollView(
              controller: controller,
              physics: physics,
              slivers: [
                if (showTracks && allMappedTracks.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Text(
                            _searchFilter == 'tracks'
                                ? 'Songs'
                                : AppStrings.of(context).topResults,
                            style: _sectionStyle(isDark),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            CupertinoIcons.chevron_forward,
                            size: 16,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SearchTrackSliver(
                    layout: SearchLayout.from(context.read<SettingsService>().searchLayout),
                    tracks: allMappedTracks,
                    count: _searchFilter == 'tracks'
                        ? allMappedTracks.length : allMappedTracks.take(5).length,
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                ],
                if (showArtists && _results!.artists.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).artists,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 160 + MediaQuery.textScalerOf(context).scale(22),
                      itemWidth: 100,
                      itemSpacing: 15,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.artists.length,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(right: 15),
                          child: AddonArtistCard(
                              artist: _results!.artists[i], isDark: isDark),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                ],
                if (showAlbums && _results!.albums.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).albums,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 215,
                      itemWidth: 144,
                      itemSpacing: 14,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.albums.length,
                        itemBuilder: (context, i) => AddonAlbumCard(
                            album: _results!.albums[i], isDark: isDark),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                ],
                if (showPlaylists && _results!.playlists.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: HorizontalScrollWrapper(
                      title: AppStrings.of(context).playlists,
                      titleStyle: _sectionStyle(isDark),
                      listHeight: 215,
                      itemWidth: 144,
                      itemSpacing: 14,
                      builder: (context, c) => ListView.builder(
                        controller: c,
                        scrollDirection: Axis.horizontal,
                        itemCount: _results!.playlists.length,
                        itemBuilder: (context, i) => AddonPlaylistCard(
                            playlist: _results!.playlists[i], isDark: isDark),
                      ),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: context.read<SettingsService>().uiStyle ==
                            AppUiStyle.liquid
                        ? LiquidGlassTheme.scrollBottomClearance(context)
                        : 24,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  TextStyle _sectionStyle(bool isDark) {
    final uiStyle = context.read<SettingsService>().uiStyle;
    return TextStyle(
      fontFamily: uiStyle == AppUiStyle.mornye ? 'Google Sans Flex' : null,
      color: isDark ? Colors.white : Colors.black,
      fontSize: uiStyle == AppUiStyle.mornye ? 21 : 20,
      fontWeight: FontWeight.w700,
      letterSpacing: uiStyle == AppUiStyle.mornye ? -0.3 : 0,
    );
  }
}

class AddonAlbumCard extends StatelessWidget {
  final AddonAlbum album;
  final bool isDark;

  const AddonAlbumCard({super.key, required this.album, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final scheme = Theme.of(context).colorScheme;
    final coverRadius = switch (uiStyle) {
      AppUiStyle.aurora => 16.0,
      AppUiStyle.mornye => 10.0,
      AppUiStyle.monolith => 0.0,
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => 12.0,
      AppUiStyle.monochrome => 8.0,
      AppUiStyle.softTouch => 16.0,
      AppUiStyle.soft3d => 14.0,
      AppUiStyle.liquid || AppUiStyle.nightGlow || AppUiStyle.outlinePop || AppUiStyle.beatboss => 12.0,
    };

    final artwork = Container(
      width: uiStyle == AppUiStyle.aurora ? 124 : 140,
      height: uiStyle == AppUiStyle.aurora ? 124 : 140,
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.black12,
        borderRadius: BorderRadius.circular(coverRadius),
        border: uiStyle == AppUiStyle.mornye
            ? Border.all(
                color: MornyeTheme.hairlineBorder(isDark),
                width: 0.5,
              )
            : null,
        boxShadow: uiStyle == AppUiStyle.mornye
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: album.artworkURL != null
          ? Hero(
              tag: album.id,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(coverRadius),
                child: CachedNetworkImage(
                  imageUrl: album.artworkURL!,
                  fit: BoxFit.cover,
                  memCacheWidth:
                      (140 * MediaQuery.devicePixelRatioOf(context)).round(),
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.error),
                ),
              ),
            )
          : const Icon(Icons.album, size: 60, color: Colors.white24),
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddonDetailScreen(
              id: album.id,
              type: AddonDetailType.album,
              addonId: album.addonId,
              initialTitle: album.title,
              initialArtwork: album.artworkURL,
            ),
          ),
        );
      },
      child: uiStyle == AppUiStyle.liquid
          ? Container(
              width: 144,
              margin: const EdgeInsets.only(right: 14),
              child: LiquidGlassTheme.glassSurface(
                radius: 16.0,
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(aspectRatio: 1, child: artwork),
                    const SizedBox(height: 8),
                    Text(
                      album.title,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            album.artist,
                            style: TextStyle(
                                color: isDark
                                    ? Colors.white54
                                    : Colors.black45,
                                fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          : Container(
              width: 144,
              margin: const EdgeInsets.only(right: 14),
              padding: uiStyle == AppUiStyle.aurora
                  ? const EdgeInsets.all(10)
                  : EdgeInsets.zero,
              decoration: uiStyle == AppUiStyle.aurora
                  ? BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    )
                  : null,
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            artwork,
            const SizedBox(height: 8),
            Text(
              album.title,
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.w600, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    album.artist,
                    style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (album.infoText != null && album.infoText!.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.black12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      album.infoText!,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AddonArtistCard extends StatelessWidget {
  final AddonArtist artist;
  final bool isDark;

  const AddonArtistCard({super.key, required this.artist, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddonDetailScreen(
              id: artist.id,
              type: AddonDetailType.artist,
              addonId: artist.addonId,
              initialTitle: artist.name,
              initialArtwork: artist.artworkURL,
            ),
          ),
        );
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 15),
        child: Column(
          children: [
            Stack(children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.black12,
                shape: BoxShape.circle,
              ),
              child: artist.artworkURL != null
                  ? Hero(
                      tag: artist.id,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(70),
                        child: CachedNetworkImage(
                          imageUrl: artist.artworkURL!,
                          fit: BoxFit.cover,
                          memCacheWidth:
                      (140 * MediaQuery.devicePixelRatioOf(context)).round(),
                          placeholder: (context, url) =>
                              const Center(child: CircularProgressIndicator()),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.error),
                        ),
                      ),
                    )
                  : const Icon(Icons.person, size: 60, color: Colors.white24),
            ),
            PositionedDirectional(
              end: 0, bottom: 0,
              child: ArtistFollowButton(artist: artist),
            ),
            ]),
            const SizedBox(height: 8),
            Text(
              artist.name,
              textAlign: TextAlign.center,
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.w600, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (artist.infoText != null && artist.infoText!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black12,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  artist.infoText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AddonPlaylistCard extends StatelessWidget {
  final AddonPlaylist playlist;
  final bool isDark;

  const AddonPlaylistCard({super.key, required this.playlist, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddonDetailScreen(
              id: playlist.id,
              type: AddonDetailType.playlist,
              addonId: playlist.addonId,
              initialTitle: playlist.title,
              initialArtwork: playlist.artworkURL,
            ),
          ),
        );
      },
      child: context.select<SettingsService, AppUiStyle>((s) => s.uiStyle) ==
              AppUiStyle.liquid
          ? Container(
              width: 144,
              margin: const EdgeInsets.only(right: 14),
              child: LiquidGlassTheme.glassSurface(
                radius: 16.0,
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.black12,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: playlist.artworkURL != null
                            ? Hero(
                                tag: playlist.id,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl: playlist.artworkURL!,
                                    fit: BoxFit.cover,
                                    memCacheWidth:
                      (140 * MediaQuery.devicePixelRatioOf(context)).round(),
                                    placeholder: (context, url) => const Center(
                                        child: CircularProgressIndicator()),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.error),
                                  ),
                                ),
                              )
                            : const Icon(Icons.queue_music,
                                size: 60, color: Colors.white24),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      playlist.title,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      playlist.creator ?? 'Playlist',
                      style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black45,
                          fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            )
          : Container(
              width: 140,
              margin: const EdgeInsets.only(right: 15),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.black12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: playlist.artworkURL != null
                  ? Hero(
                      tag: playlist.id,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: playlist.artworkURL!,
                          fit: BoxFit.cover,
                          memCacheWidth:
                      (140 * MediaQuery.devicePixelRatioOf(context)).round(),
                          placeholder: (context, url) =>
                              const Center(child: CircularProgressIndicator()),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.error),
                        ),
                      ),
                    )
                  : const Icon(Icons.queue_music, size: 60, color: Colors.white24),
            ),
            const SizedBox(height: 8),
            Text(
              playlist.title,
              style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.w600, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    playlist.creator ?? 'Playlist',
                    style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (playlist.infoText != null && playlist.infoText!.isNotEmpty) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.black12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      playlist.infoText!,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
