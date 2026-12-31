import 'dart:convert' show utf8;
import 'package:file_picker/file_picker.dart';
import '../../core/services/imported_lyrics.dart';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../core/models/models.dart';
import '../../core/models/lyrics_text_style.dart';
import '../../core/theme/reference_theme.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/services/local_library_service.dart';
import '../player/styles/reference_controls.dart';
import '../queue/queue_screen.dart';
import '../shared/beatboss_motion.dart';
import '../settings/settings_screen.dart' show HrirSettingsPage;
import '../../core/services/addon_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/aurora_icons.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/mornye_theme.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/lyrics_script_service.dart';
import '../../core/services/settings_service.dart';
import '../player/artwork_theme.dart';
import '../shared/marquee_text.dart';
import '../shared/universal_image.dart';
import 'lyrics_card_sheet.dart';
import 'lyrics_tools.dart';

part 'reference_lyrics_player.dart';

/// Lyrics Screen - album-themed draggable lyrics card for mobile fullscreen.
class LyricsScreen extends StatelessWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    if (settings.uiStyle.hasReferenceLyrics) {
      return const ReferenceLyricsPlayer();
    }
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;
    final isDark = settings.isDarkMode;

    return DraggableScrollableSheet(
      initialChildSize: 1.0,
      minChildSize: 0.45,
      maxChildSize: 1.0,
      snap: true,
      snapSizes: const [0.7, 1.0],
      builder: (context, scrollController) {
        return ArtworkTheme(
          imageUrl: track?.displayImage,
          enabled: settings.useDynamicPlayerColors,
          builder: (context, scheme) {
            final uiStyle = settings.uiStyle;
            final topRadius = switch (uiStyle) {
              AppUiStyle.aurora => 28.0,
              AppUiStyle.mornye => 32.0,
              AppUiStyle.liquid => LiquidGlassTheme.radiusLarge,
              AppUiStyle.monolith => 0.0,
              AppUiStyle.retroAnalog => 6.0,
              AppUiStyle.cyberpunk => 2.0,
              AppUiStyle.amoledBlack => 24.0,
              AppUiStyle.monochrome => 12.0,
              AppUiStyle.softTouch => 28.0,
              AppUiStyle.soft3d => 20.0,
              AppUiStyle.nightGlow ||
              AppUiStyle.outlinePop ||
              AppUiStyle.beatboss =>
                24.0,
            };
            final topPad = MediaQuery.viewPaddingOf(context).top;
            final karaokeGlass =
                settings.karaokeLyrics && uiStyle == AppUiStyle.liquid;
            final base = karaokeGlass
                ? LiquidGlassTheme.scaffoldBackground(isDark)
                : (isDark ? AppTheme.darkBackground : AppTheme.lightBackground);
            final backdropScheme = karaokeGlass
                ? scheme.copyWith(
                    primaryContainer: Color.alphaBlend(
                        scheme.primaryContainer
                            .withValues(alpha: isDark ? 0.25 : 0.15),
                        base))
                : scheme;
            final content = SafeArea(
              top: false,
              bottom: false,
              child: Column(
                children: [
                  // Drag handle
                  Container(
                    margin: EdgeInsets.only(
                        top: topPad > 0 ? topPad + 8 : 10, bottom: 6),
                    width: uiStyle == AppUiStyle.mornye ? 36 : 40,
                    height: uiStyle == AppUiStyle.mornye ? 5 : 4,
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  // Compact track header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 10, 12),
                    child: Row(
                      children: [
                        if (track != null && track.displayImage.isNotEmpty) ...[
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                switch (uiStyle) {
                                  AppUiStyle.monolith => 0.0,
                                  AppUiStyle.aurora ||
                                  AppUiStyle.liquid =>
                                    12.0,
                                  AppUiStyle.retroAnalog => 6.0,
                                  AppUiStyle.cyberpunk => 2.0,
                                  AppUiStyle.amoledBlack => 8.0,
                                  AppUiStyle.monochrome => 4.0,
                                  AppUiStyle.softTouch => 14.0,
                                  AppUiStyle.soft3d => 12.0,
                                  AppUiStyle.mornye ||
                                  AppUiStyle.nightGlow ||
                                  AppUiStyle.outlinePop ||
                                  AppUiStyle.beatboss =>
                                    10.0,
                                },
                              ),
                              boxShadow: uiStyle == AppUiStyle.monolith
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.28),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                switch (uiStyle) {
                                  AppUiStyle.monolith => 0.0,
                                  AppUiStyle.aurora ||
                                  AppUiStyle.liquid =>
                                    12.0,
                                  AppUiStyle.retroAnalog => 6.0,
                                  AppUiStyle.cyberpunk => 2.0,
                                  AppUiStyle.amoledBlack => 8.0,
                                  AppUiStyle.monochrome => 4.0,
                                  AppUiStyle.softTouch => 14.0,
                                  AppUiStyle.soft3d => 12.0,
                                  AppUiStyle.mornye ||
                                  AppUiStyle.nightGlow ||
                                  AppUiStyle.outlinePop ||
                                  AppUiStyle.beatboss =>
                                    10.0,
                                },
                              ),
                              child: AppArtworkImage(
                                imageUrl: track.displayImage,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                memCacheWidth: artworkCacheWidth(context, 44),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MarqueeText(
                                track?.title ?? 'Lyrics',
                                style: TextStyle(
                                  fontFamily: uiStyle == AppUiStyle.mornye
                                      ? 'Google Sans Flex'
                                      : null,
                                  color: isDark ? Colors.white : Colors.black,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (track != null)
                                MarqueeText(
                                  track.artist,
                                  style: TextStyle(
                                    color:
                                        (isDark ? Colors.white : Colors.black)
                                            .withValues(alpha: 0.62),
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 26,
                            color: (isDark ? Colors.white : Colors.black)
                                .withValues(alpha: 0.72),
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: uiStyle == AppUiStyle.mornye
                        ? MornyeTheme.hairlineBorder(isDark)
                        : (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: 0.08),
                  ),
                  Expanded(
                    child: LyricsList(
                      scrollController: scrollController,
                      isDark: isDark,
                      showHeader: false,
                    ),
                  ),
                ],
              ),
            );

            if (uiStyle == AppUiStyle.mornye) {
              return ClipRRect(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(topRadius)),
                child: MornyeTheme.glassBlur(
                  sigma: 32,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        scheme.primary.withValues(alpha: isDark ? 0.14 : 0.08),
                        MornyeTheme.glassFill(isDark),
                      ),
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(topRadius)),
                      border: Border(
                        top: BorderSide(
                          color: MornyeTheme.hairlineBorder(isDark),
                          width: 0.6,
                        ),
                      ),
                    ),
                    child: content,
                  ),
                ),
              );
            }

            if (uiStyle == AppUiStyle.monolith) {
              return Material(
                color: MonolithTheme.scaffoldBackground(isDark),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: MonolithTheme.border(isDark),
                        width: 1,
                      ),
                    ),
                  ),
                  child: content,
                ),
              );
            }

            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(topRadius)),
                border: Border(
                  top: BorderSide(
                    color: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.12),
                    width: 0.8,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: ArtworkGradient(
                scheme: backdropScheme,
                base: base,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(topRadius)),
                child: content,
              ),
            );
          },
        );
      },
    );
  }
}

class LyricsList extends StatefulWidget {
  final ScrollController? scrollController;
  final bool isDark;
  final bool showHeader;
  final VoidCallback? onClose;
  final bool showQuickTools;
  final bool referenceLayout;
  final bool compactReferenceLayout;

  const LyricsList({
    this.scrollController,
    required this.isDark,
    this.showHeader = true,
    this.showQuickTools = true,
    this.referenceLayout = false,
    this.compactReferenceLayout = false,
    this.onClose,
    super.key,
  });

  @override
  State<LyricsList> createState() => _LyricsListState();
}

class _LyricsListState extends State<LyricsList> {
  ScrollController? _activeScrollController;
  int _prevIndex = -1;
  String? _prevTrackId;
  List<LyricLine>? _previousLyrics;
  final Map<int, GlobalKey> _itemKeys = {};
  final Set<int> _selectedCardIndices = {};
  DateTime? _pauseAutoScrollUntil;
  String? _scriptMode;
  int _scriptGeneration = 0;
  List<String>? _scriptLines;
  List<List<String>>? _scriptWords;
  bool _scriptLoading = false;

  void _refreshTransliteration({
    required String trackId,
    required List<LyricLine> lyrics,
    required String mode,
  }) {
    // Drop both overlays before rendering a replacement. A provider can
    // return the same first line and line count with different later lyrics.
    final generation = ++_scriptGeneration;
    _scriptMode = mode;
    _scriptLines = null;
    _scriptWords = null;
    _scriptLoading = mode != 'original' && lyrics.isNotEmpty;
    if (!_scriptLoading) return;

    final raw = lyrics.map((l) => l.text).toList(growable: false);
    final hasAnyWordSync = lyrics.any((l) => l.hasWordSync);
    final rawWords = hasAnyWordSync
        ? lyrics
            .map((l) => l.words.map((w) => w.text).toList(growable: false))
            .toList(growable: false)
        : const <List<String>>[];

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || generation != _scriptGeneration) return;
      final svc = LyricsScriptService.instance;
      try {
        final results = await Future.wait<dynamic>([
          svc.convert(trackId: trackId, rawLines: raw, mode: mode),
          if (hasAnyWordSync)
            svc.convertWordLists(
                trackId: trackId, rawWordLists: rawWords, mode: mode),
        ]);
        if (!mounted || generation != _scriptGeneration) return;
        setState(() {
          _scriptLines = results[0] as List<String>;
          _scriptWords =
              hasAnyWordSync ? results[1] as List<List<String>> : null;
          _scriptLoading = false;
        });
      } catch (_) {
        // Keep the original lyrics readable if conversion fails.
        if (!mounted || generation != _scriptGeneration) return;
        setState(() => _scriptLoading = false);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _activeScrollController = widget.scrollController;
  }

  Widget _buildLyricsScrollView(
    ScrollController controller,
    ScrollPhysics physics,
    AudioPlayerService player,
    ({
      double fontSize,
      double dimOpacity,
      bool centered,
      bool wordSync,
      bool dualScript,
      bool karaoke,
      LyricsTextStyle textStyle,
    }) lyricPrefs,
    Track? track,
  ) {
    _activeScrollController = controller;
    final scrollView = CustomScrollView(
      controller: controller,
      physics: physics,
      slivers: [
        if (widget.showHeader)
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: widget.isDark ? Colors.white30 : Colors.black26,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Text(
                        'Lyrics',
                        style: TextStyle(
                          color: widget.isDark ? Colors.white : Colors.black,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (track != null)
                        Expanded(
                          child: Text(
                            track.title,
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: widget.isDark
                                  ? Colors.white54
                                  : Colors.black45,
                              fontSize: 14,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (player.isFetchingLyrics)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryGreen),
            ),
          )
        else if (player.lyrics.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                'No lyrics loaded. Play a track to see lyrics.',
                style: TextStyle(
                  color: widget.isDark ? Colors.white54 : Colors.black45,
                  fontSize: 16,
                ),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final lyric = player.lyrics[index];
                final isActive =
                    lyric.hasTimestamp && index == player.currentLyricIndex;
                final key = _itemKeys.putIfAbsent(index, () => GlobalKey());
                final overrideText =
                    (_scriptLines != null && index < _scriptLines!.length)
                        ? _scriptLines![index]
                        : null;
                final overrideWords =
                    (_scriptWords != null && index < _scriptWords!.length)
                        ? _scriptWords![index]
                        : null;

                final selecting = _selectedCardIndices.isNotEmpty;
                final selected = _selectedCardIndices.contains(index);
                final canSelect = selected || _selectedCardIndices.length < 6;
                final ar = Localizations.localeOf(context).languageCode == 'ar';
                final label = lyricPrefs.dualScript && overrideText != null &&
                        overrideText != lyric.text
                    ? '${lyric.text}\n$overrideText'
                    : overrideText ?? lyric.text;

                void toggleSelection() {
                  setState(() {
                    if (!_selectedCardIndices.remove(index) &&
                        _selectedCardIndices.length < 6) {
                      _selectedCardIndices.add(index);
                    }
                  });
                }

                void activate() {
                  if (_selectedCardIndices.isNotEmpty) {
                    toggleSelection();
                  } else if (lyric.hasTimestamp) {
                    _pauseAutoScrollUntil = null;
                    player.seekToLyric(index);
                  }
                }

                final canActivate = selecting ? canSelect : lyric.hasTimestamp;
                final hint = selecting
                    ? canSelect
                        ? (ar ? 'تبديل تحديد السطر' : 'Toggle line selection')
                        : (ar ? 'حد التحديد ستة أسطر' : 'Six lines already selected')
                    : lyric.hasTimestamp
                        ? (ar ? 'الانتقال إلى هذا السطر' : 'Seek to this line')
                        : (ar ? 'اضغط مطولاً لتحديد السطر' : 'Long press to select this line');
                return RepaintBoundary(
                  child: Semantics(
                    key: ValueKey('lyric-actions-$index'),
                    container: true,
                    excludeSemantics: true,
                    label: label,
                    hint: hint,
                    selected: selecting ? selected : null,
                    button: canActivate,
                    onTap: canActivate ? activate : null,
                    onLongPress: canSelect ? toggleSelection : null,
                    child: _LyricRow(
                      key: key,
                      lyric: lyric,
                      displayText: overrideText,
                      displayWords: overrideWords,
                      isActive: isActive,
                      isPlaying: player.isPlaying,
                      isDark: widget.isDark,
                      baseSize: lyricPrefs.fontSize +
                          (widget.referenceLayout
                              ? (widget.compactReferenceLayout ? 3 : 7)
                              : 0),
                      referenceLayout: widget.referenceLayout,
                      compactReferenceLayout: widget.compactReferenceLayout,
                      dimOpacity: lyricPrefs.dimOpacity,
                      centered: lyricPrefs.centered,
                      wordSyncEnabled: lyricPrefs.karaoke || lyricPrefs.wordSync,
                      karaoke: lyricPrefs.karaoke,
                      style: lyricPrefs.textStyle,
                      dualScript: lyricPrefs.dualScript,
                      effectivePosition: player.effectiveLyricPosition,
                      isSelected: selected,
                      onLongPress: toggleSelection,
                      onTap: activate,
                    ),
                  ),
                );
              },
              childCount: player.lyrics.length,
            ),
          ),
        // Fill remaining space to ensure drag works on empty areas
        const SliverFillRemaining(
          hasScrollBody: false,
          child: SizedBox.shrink(),
        ),
        // Add some bottom padding so last lines can center smoothly
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
    if (!widget.referenceLayout) return scrollView;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent
        ],
        stops: [0, .07, .86, 1],
      ).createShader(bounds),
      child: scrollView,
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();
    final lyricPrefs = context.select<
        SettingsService,
        ({
          double fontSize,
          double dimOpacity,
          bool centered,
          bool wordSync,
          bool dualScript,
          bool karaoke,
          LyricsTextStyle textStyle,
        })>(
      (s) => (
        fontSize: s.lyricsFontSize,
        dimOpacity: s.lyricsDimOpacity,
        centered: widget.referenceLayout
            ? s.referenceLyricsCentered
            : s.lyricsCentered,
        wordSync: s.wordSyncedLyrics,
        dualScript: s.lyricsDualScript,
        karaoke: s.karaokeLyrics,
        textStyle: s.lyricsTextStyle,
      ),
    );
    final selectedScript =
        context.select<SettingsService, String>((s) => s.lyricsScriptMode);
    final track = player.currentTrack;
    final scriptMode = ImportedLyrics.has(track) ? 'original' : selectedScript;

    // A provider reload replaces the lyrics list even on the same track.
    // Selection and scroll anchors belong to the old lines, not their indices.
    final lyricsChanged = track?.id != _prevTrackId ||
        !identical(player.lyrics, _previousLyrics);
    if (lyricsChanged) {
      _prevTrackId = track?.id;
      _previousLyrics = player.lyrics;
      _pauseAutoScrollUntil = null;
      _itemKeys.clear();
      _selectedCardIndices.clear();
      _prevIndex = -1;
    }

    if (lyricsChanged || scriptMode != _scriptMode) {
      _refreshTransliteration(
        trackId: track?.id.toString() ?? 'unknown',
        lyrics: player.lyrics,
        mode: scriptMode,
      );
    }

    // Auto-scroll logic (paused briefly if user just scrolled manually)
    if (player.currentLyricIndex != _prevIndex) {
      _prevIndex = player.currentLyricIndex;
      final paused = _pauseAutoScrollUntil != null &&
          DateTime.now().isBefore(_pauseAutoScrollUntil!);
      if (_prevIndex != -1 && !paused) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToIndex(_prevIndex);
        });
      }
    }

    Future<void> findLine() async {
      final lines = player.lyrics;
      final index = await Navigator.of(context).push<int>(
        MaterialPageRoute<int>(builder: (_) =>
            LyricsFinder(lines: lines, display: _scriptLines)),
      );
      if (!mounted || index == null || !identical(player.lyrics, lines)) return;
      if (lines[index].hasTimestamp) {
        _pauseAutoScrollUntil = null;
        await player.seekToLyric(index);
      } else {
        _pauseAutoScrollUntil = DateTime.now().add(const Duration(seconds: 3));
      }
      if (mounted && identical(player.lyrics, lines)) _scrollToIndex(index);
    }

    void openCardEditor([List<int>? explicitIndices]) {
      if (track == null || player.lyrics.isEmpty) return;
      final int startIdx;
      final int count;
      if (explicitIndices != null && explicitIndices.isNotEmpty) {
        final sorted = List<int>.from(explicitIndices)..sort();
        startIdx = sorted.first;
        count = (sorted.last - sorted.first + 1).clamp(1, 6);
      } else {
        startIdx = player.currentLyricIndex >= 0 ? player.currentLyricIndex : 0;
        count = 3.clamp(1, player.lyrics.length - startIdx);
      }
      final allTexts = [
        for (var i = 0; i < player.lyrics.length; i++)
          (_scriptLines != null &&
                  i < _scriptLines!.length &&
                  _scriptLines![i].trim().isNotEmpty)
              ? _scriptLines![i]
              : player.lyrics[i].text,
      ];
      LyricsCardSheet.show(
        context,
        track: track,
        allLyrics: player.lyrics,
        allDisplayTexts: allTexts,
        initialStartIndex: startIdx,
        initialLineCount: count,
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            // Quick lyrics header
            if (widget.showQuickTools)
              _LyricsQuickBar(
                isDark: widget.isDark,
                onClose: widget.onClose,
                scriptLoading: _scriptLoading,
                onFind: player.lyrics.isNotEmpty && _selectedCardIndices.isEmpty
                    ? findLine : null,
                onShareCard: (track != null && player.lyrics.isNotEmpty)
                    ? () => openCardEditor(
                          _selectedCardIndices.isNotEmpty
                              ? _selectedCardIndices.toList()
                              : null,
                        )
                    : null,
              ),
            Expanded(
              child: NotificationListener<UserScrollNotification>(
                onNotification: (notification) {
                  _pauseAutoScrollUntil =
                      DateTime.now().add(const Duration(seconds: 3));
                  return false;
                },
                child: widget.scrollController != null
                    ? _buildLyricsScrollView(
                        widget.scrollController!,
                        const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        player,
                        lyricPrefs,
                        track,
                      )
                    : SilkyScroll(
                        builder: (context, controller, physics, _) =>
                            _buildLyricsScrollView(
                          controller,
                          AlwaysScrollableScrollPhysics(parent: physics),
                          player,
                          lyricPrefs,
                          track,
                        ),
                      ),
              ),
            ),
          ],
        ),
        if (_selectedCardIndices.isNotEmpty)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(
                  context.read<SettingsService>().uiStyle == AppUiStyle.monolith
                      ? 0
                      : 20),
              color: widget.isDark
                  ? const Color(0xFF1E2028)
                  : const Color(0xFFFFFFFF),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      '${_selectedCardIndices.length} selected',
                      style: TextStyle(
                        color: widget.isDark ? Colors.white : Colors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          setState(() => _selectedCardIndices.clear()),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: () {
                        final list = _selectedCardIndices.toList();
                        setState(() => _selectedCardIndices.clear());
                        openCardEditor(list);
                      },
                      icon: const Icon(Icons.style_rounded, size: 17),
                      label: const Text('Create Card'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _scrollToIndex(int index) {
    final scrollCtrl = _activeScrollController;
    if (!mounted || scrollCtrl == null || !scrollCtrl.hasClients) return;

    final reduce = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final karaoke = context.read<SettingsService>().karaokeLyrics;
    final follow =
        reduce ? Duration.zero : Duration(milliseconds: karaoke ? 300 : 420);
    final ctx = _itemKeys[index]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.40,
        duration: follow,
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // Fallback when target row hasn't been laid out yet in SliverList.
    final baseSize = context.read<SettingsService>().lyricsFontSize;
    final approxLineHeight = widget.referenceLayout
        ? (widget.compactReferenceLayout
            ? 16.0 + (baseSize + 5) * 1.18
            : 18.0 + (baseSize + 9) * 1.23)
        : 28.0 + (baseSize + (karaoke ? 5 : 2)) * 1.4;
    final headerHeight = widget.showHeader ? 90.0 : 0.0;
    final viewportHeight = scrollCtrl.position.viewportDimension;
    var target =
        headerHeight + (index * approxLineHeight) - viewportHeight * 0.40;
    target = target.clamp(0.0, scrollCtrl.position.maxScrollExtent);

    if (reduce) {
      scrollCtrl.jumpTo(target);
      return;
    }
    scrollCtrl.animateTo(
      target,
      duration: follow,
      curve: Curves.easeOutCubic,
    );
  }
}

/// Synthetic lines use the production lyric renderer without a playback clock.
class LyricsSample extends StatefulWidget {
  const LyricsSample({
    super.key,
    required this.size,
    required this.opacity,
    required this.centered,
    required this.karaoke,
    this.textStyle = LyricsTextStyle.plain,
  });

  final double size;
  final double opacity;
  final bool centered;
  final bool karaoke;
  final LyricsTextStyle textStyle;

  @override
  State<LyricsSample> createState() => _LyricsSampleState();
}

class _LyricsSampleState extends State<LyricsSample> {
  int active = 0;

  @override
  Widget build(BuildContext context) {
    final style = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final reference = style.hasReferenceLyrics;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final lines = rtl
        ? const ['نمشي على ضو القمر', 'والليل يغنّي معانا']
        : const ['Silver sky', 'Take me home'];
    return ColoredBox(
      // Follow the theme surface rather than a fixed black: a pinned preview
      // sits inside a themed card, and a hard black block there reads as a
      // rendering fault rather than a lyric sheet.
      color: style == AppUiStyle.outlinePop
          ? const Color(0xFFFFF7E7)
          : Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++)
            Semantics(
              button: true,
              selected: i == active,
              child: _LyricRow(
                lyric: LyricLine(
                  timestamp: Duration(seconds: i + 1),
                  text: lines[i],
                ),
                isActive: i == active,
                referenceLayout: reference,
                compactReferenceLayout: reference,
                isPlaying: false,
                isDark: dark,
                baseSize: widget.size + (reference ? 3 : 0),
                dimOpacity: widget.opacity,
                centered: widget.centered,
                wordSyncEnabled: false,
                karaoke: widget.karaoke,
                style: widget.textStyle,
                effectivePosition: Duration.zero,
                onTap: () => setState(() => active = i),
              ),
            ),
        ],
      ),
    );
  }
}

class _LyricRow extends StatefulWidget {
  final LyricLine lyric;
  final String? displayText;
  final List<String>? displayWords;
  final bool isActive;
  final bool referenceLayout;
  final bool compactReferenceLayout;
  final bool isPlaying;
  final bool isDark;
  final double baseSize;
  final double dimOpacity;
  final bool centered;
  final bool wordSyncEnabled;
  final bool karaoke;
  final LyricsTextStyle style;
  final bool dualScript;
  final Duration effectivePosition;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelected;

  const _LyricRow({
    super.key,
    required this.lyric,
    this.displayText,
    this.displayWords,
    required this.isActive,
    required this.referenceLayout,
    required this.compactReferenceLayout,
    required this.isPlaying,
    required this.isDark,
    required this.baseSize,
    required this.dimOpacity,
    required this.centered,
    required this.wordSyncEnabled,
    required this.karaoke,
    required this.style,
    this.dualScript = false,
    required this.effectivePosition,
    required this.onTap,
    this.onLongPress,
    this.isSelected = false,
  });

  @override
  State<_LyricRow> createState() => _LyricRowState();
}

class _LyricRowState extends State<_LyricRow>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  Ticker? _syncTicker;
  Duration _anchorPos = Duration.zero;
  DateTime _anchorTime = DateTime.now();
  ValueNotifier<Duration>? _positionNotifier;

  bool get _shouldInterpolate =>
      widget.isActive &&
      widget.isPlaying &&
      widget.wordSyncEnabled &&
      widget.lyric.hasWordSync;

  void _onPositionTick() {
    if (!mounted) return;
    _anchorPos = context.read<AudioPlayerService>().effectiveLyricPosition;
    _anchorTime = DateTime.now();
  }

  void _syncPositionListener() {
    final notifier = _shouldInterpolate
        ? context.read<AudioPlayerService>().positionNotifier
        : null;
    if (notifier == _positionNotifier) return;
    _positionNotifier?.removeListener(_onPositionTick);
    _positionNotifier = notifier;
    _positionNotifier?.addListener(_onPositionTick);
  }

  @override
  void initState() {
    super.initState();
    _anchorPos = widget.effectivePosition;
    _anchorTime = DateTime.now();
    _syncTickerState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPositionListener();
  }

  @override
  void didUpdateWidget(covariant _LyricRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.effectivePosition != oldWidget.effectivePosition ||
        widget.isActive != oldWidget.isActive ||
        widget.isPlaying != oldWidget.isPlaying) {
      _anchorPos = widget.effectivePosition;
      _anchorTime = DateTime.now();
    }
    _syncPositionListener();
    _syncTickerState();
  }

  void _syncTickerState() {
    if (_shouldInterpolate) {
      _syncTicker ??= createTicker((_) {
        if (mounted) setState(() {});
      });
      if (!_syncTicker!.isActive) {
        _syncTicker!.start();
      }
    } else {
      _syncTicker?.stop();
    }
  }

  @override
  void dispose() {
    _positionNotifier?.removeListener(_onPositionTick);
    _syncTicker?.dispose();
    super.dispose();
  }

  Duration get _smoothPosition {
    if (!_shouldInterpolate) return widget.effectivePosition;
    final delta = DateTime.now().difference(_anchorTime);
    final capped = delta > const Duration(milliseconds: 220)
        ? const Duration(milliseconds: 220)
        : (delta.isNegative ? Duration.zero : delta);
    return _anchorPos + capped;
  }

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final lyricStyle = widget.style;
    final outline = widget.referenceLayout && uiStyle == AppUiStyle.outlinePop;
    final glow = widget.referenceLayout && uiStyle == AppUiStyle.nightGlow;
    final baseColor = outline
        ? ReferenceTheme.ink
        : widget.isDark
            ? Colors.white
            : Colors.black;
    final timed = widget.lyric.hasTimestamp;
    final karaoke = timed && widget.karaoke;
    final activeKaraoke = karaoke && widget.isActive;
    final transition = MotionScope.resolve(context, BeatBossMotion.lyricLine);
    final highContrast = MediaQuery.highContrastOf(context);
    final activeColor = activeKaraoke && !widget.referenceLayout && !highContrast
        ? (widget.isDark
            ? Color.lerp(
                Theme.of(context).colorScheme.primary, Colors.white, 0.35)!
            : Color.lerp(
                Theme.of(context).colorScheme.primary, Colors.black, .72)!)
        : baseColor;
    final normalAlpha = !timed
        ? 0.88
        : widget.isActive
            ? 1.0
            : (_hovered
                ? (widget.dimOpacity + 0.30).clamp(0.42, 0.85)
                : (widget.dimOpacity * lyricStyle.dimScale).clamp(
                    LyricsDefaults.minimumDim(
                      reference: widget.referenceLayout,
                      karaoke: karaoke,
                    ),
                    LyricsDefaults.maxDim,
                  ));

    final targetAlpha = highContrast ? normalAlpha.clamp(LyricsDefaults.highContrastDim, 1.0) : normalAlpha;
    final textAlign = widget.centered ? TextAlign.center : TextAlign.start;

    // Keep layout fontSize constant across active/inactive states so lines never
    // suddenly wrap from 1 line to 2 lines; use paint-only AnimatedScale instead.
    // Merge onto the ambient body text style so custom fonts apply to both
    // active and non-active lyrics.
    // The chosen lyric style owns type, weight, spacing and line height. The
    // user's size, brightness and alignment still apply on top of it.
    final layoutFontSize = widget.baseSize + lyricStyle.sizeOffset;
    final themeBody = Theme.of(context).textTheme.bodyMedium;
    final textStyle = (themeBody ?? const TextStyle()).copyWith(
      fontFamily: lyricStyle.fontFamily,
      fontFamilyFallback: [lyricStyle.arabicFamily],
      letterSpacing: lyricStyle.letterSpacing,
      color: activeColor.withValues(alpha: targetAlpha),
      fontSize: layoutFontSize,
      fontWeight: widget.referenceLayout
          ? FontWeight.w800
          : widget.isActive
              ? lyricStyle.activeWeight
              : lyricStyle.inactiveWeight,
      height: widget.referenceLayout
          ? (widget.compactReferenceLayout ? 1.18 : 1.23)
          : lyricStyle.height,
      shadows: glow && widget.isActive && !highContrast
          ? [
              Shadow(
                  color: ReferenceTheme.mint.withValues(alpha: .65),
                  blurRadius: 18)
            ]
          : null,
    );

    final hasOverride =
        widget.displayText != null && widget.displayText != widget.lyric.text;
    final canWordSyncTrans = widget.wordSyncEnabled &&
        widget.isActive &&
        widget.lyric.hasWordSync &&
        (!hasOverride ||
            (widget.displayWords != null &&
                widget.displayWords!.length == widget.lyric.words.length));
    final canWordSyncOrig =
        widget.wordSyncEnabled && widget.isActive && widget.lyric.hasWordSync;

    Widget _buildLineText() {
      return canWordSyncTrans
          ? _WordSyncedLine(
              line: widget.lyric,
              displayWords: widget.displayWords,
              position: _smoothPosition,
              textAlign: textAlign,
              style: textStyle,
              activeColor: activeColor,
              dimmedColor:
                  baseColor.withValues(alpha: highContrast ? LyricsDefaults.highContrastDim : (activeKaraoke ? .58 : .42)),
            )
          : AnimatedDefaultTextStyle(
              duration: transition,
              curve: Curves.easeOutCubic,
              textAlign: textAlign,
              style: textStyle,
              child: Text(widget.displayText ?? widget.lyric.text),
            );
    }

    Widget buildMainLine() {
      final line = _buildLineText();
      if (!lyricStyle.marksActiveLine || !widget.isActive) return line;
      // A drawn marker, not a character: no bundled font carries the triangle
      // glyph this style wants, and a missing glyph would show as a box.
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: widget.centered
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.play_arrow_rounded,
                size: layoutFontSize * 0.62,
                color: activeColor.withValues(alpha: targetAlpha)),
          ),
          const SizedBox(width: 6),
          Flexible(child: line),
        ],
      );
    }

    Widget lineContent;
    if (widget.dualScript && hasOverride) {
      final origAlpha = highContrast ? LyricsDefaults.highContrastDim : (targetAlpha * 0.62).clamp(0.12, 0.72);
      final origStyle = textStyle.copyWith(
        fontSize: layoutFontSize * 0.84,
        fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w500,
        color: baseColor.withValues(alpha: origAlpha),
      );
      final origLine = canWordSyncOrig
          ? _WordSyncedLine(
              line: widget.lyric,
              displayWords: null,
              position: _smoothPosition,
              textAlign: textAlign,
              style: origStyle,
              activeColor: baseColor.withValues(alpha: highContrast ? 1 : 0.74),
              dimmedColor: baseColor.withValues(alpha: highContrast ? LyricsDefaults.highContrastDim : 0.30),
            )
          : AnimatedDefaultTextStyle(
              duration: transition,
              curve: Curves.easeOutCubic,
              textAlign: textAlign,
              style: origStyle,
              child: Text(widget.lyric.text),
            );

      lineContent = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: widget.centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          origLine,
          const SizedBox(height: 3),
          buildMainLine(),
        ],
      );
    } else {
      lineContent = buildMainLine();
    }

    // Mornye signature: subtle blur on inactive lyrics lines when not hovered
    if (timed &&
        !highContrast &&
        !widget.karaoke &&
        uiStyle == AppUiStyle.mornye &&
        !widget.isActive &&
        !_hovered) {
      lineContent = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 1.4, sigmaY: 1.4),
        child: lineContent,
      );
    }

    if (widget.referenceLayout) {
      final sticker = outline && (widget.isActive || widget.isSelected);
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: 9, vertical: widget.compactReferenceLayout ? 3 : 4),
            child: Align(
              alignment: widget.centered
                  ? Alignment.center
                  : AlignmentDirectional.centerStart,
              child: DecoratedBox(
                decoration: sticker
                    ? ReferenceTheme.outline(
                        color: widget.isSelected
                            ? Colors.white
                            : ReferenceTheme.lime,
                        radius: 12,
                        depth: 3,
                      )
                    : BoxDecoration(
                        color: widget.isSelected
                            ? ReferenceTheme.nightPanel
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: widget.compactReferenceLayout ? 4 : 5),
                  child: lineContent,
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (activeKaraoke && uiStyle == AppUiStyle.liquid && !widget.isSelected) {
      // The glass capsule hugs the line, so the capsule itself is what gets
      // placed: centring the text inside a full-width capsule left the line
      // pinned to the left edge and the capsule's edge outside the row.
      lineContent = Align(
        alignment: widget.centered
            ? Alignment.center
            : AlignmentDirectional.centerStart,
        child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: LiquidGlassTheme.glassSurface(
                  radius: 18,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                        width: 3,
                        // Inset from the capsule's rounded edge, otherwise the
                        // corner clips the accent bar in half.
                        margin: const EdgeInsetsDirectional.only(
                            start: 6, top: 6, bottom: 6),
                        decoration: BoxDecoration(
                            color: activeColor,
                            borderRadius: BorderRadius.circular(2))),
                  ),
                ),
              ),
            ),
          ),
          Padding(
              // Room for the accent bar that sits inside the capsule.
              padding: const EdgeInsetsDirectional.only(start: 15, end: 9),
              child: lineContent),
        ],
      ));
    } else if (karaoke) {
      // Reserve the same line width so emphasis never changes wrapping.
      lineContent = Padding(
          padding: const EdgeInsetsDirectional.only(start: 11, end: 5),
          child: lineContent);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: (uiStyle == AppUiStyle.aurora && widget.isActive) ||
                  widget.isSelected
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 4)
              : EdgeInsets.zero,
          padding: EdgeInsets.symmetric(
            horizontal: (uiStyle == AppUiStyle.aurora && widget.isActive) ||
                    widget.isSelected
                ? 14
                : 26,
            vertical: (uiStyle == AppUiStyle.aurora && widget.isActive) ||
                    widget.isSelected
                ? 12
                : 14,
          ),
          decoration: widget.isSelected
              ? BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(
                      uiStyle == AppUiStyle.monolith ? 0 : 14),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.5),
                  ),
                )
              : (uiStyle == AppUiStyle.aurora && widget.isActive
                  ? BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(18),
                    )
                  : (activeKaraoke && uiStyle != AppUiStyle.liquid
                      ? BoxDecoration(
                          color: activeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                              uiStyle == AppUiStyle.monolith ? 0 : 18),
                        )
                      : null)),
          child: AnimatedScale(
            scale: widget.isActive
                ? (lyricStyle.activeScale > 1.0
                    ? lyricStyle.activeScale
                    : (karaoke ? 1.045 : 1.05))
                : 1.0,
            alignment:
                widget.centered
                    ? Alignment.center
                    : AlignmentDirectional.centerStart.resolve(
                        Directionality.of(context)),
            duration: transition,
            curve: Curves.easeOutCubic,
            child: Semantics(
              selected: widget.isActive,
              child: lineContent,
            ),
          ),
        ),
      ),
    );
  }
}

class _LyricsQuickBar extends StatefulWidget {
  final bool isDark;
  final VoidCallback? onClose;
  final bool scriptLoading;
  final VoidCallback? onShareCard;
  final VoidCallback? onFind;

  const _LyricsQuickBar({
    required this.isDark,
    this.onClose,
    this.scriptLoading = false,
    this.onShareCard,
    this.onFind,
  });

  @override
  State<_LyricsQuickBar> createState() => _LyricsQuickBarState();
}

class _LyricsQuickBarState extends State<_LyricsQuickBar> {
  bool _editingImport = false;

  Future<void> _openEditor(AudioPlayerService player, Track track) async {
    if (_editingImport) return;
    setState(() => _editingImport = true);
    try {
      final source = await ImportedLyrics.read(track);
      if (!mounted || source == null) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) =>
            ImportedLyricsEditor(track: track, source: source)),
      );
      if (saved != true) return;
      final now = player.currentTrack;
      if (now != null && now.id == track.id && now.addonId == track.addonId) {
        await player.reloadLyricsWithProvider(player.preferredLyricsAddonId);
      }
    } catch (_) {
      if (!mounted) return;
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          ar ? 'تعذّر فتح الكلمات' : 'Could not open local lyrics.')));
    } finally {
      if (mounted) setState(() => _editingImport = false);
    }
  }

  Future<void> _editLyrics(AudioPlayerService player, Track track) async {
    if (_editingImport) return;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final removing = ImportedLyrics.has(track);
    final key = ImportedLyrics.key(track);
    bool current() {
      if (!mounted) return false;
      final now = player.currentTrack;
      return now != null && now.id.trim().isNotEmpty &&
          ImportedLyrics.key(now) == key;
    }

    setState(() => _editingImport = true);
    try {
      String? source;
      String? excerpt;
      if (!removing) {
        // iOS can omit .lrc from a custom type filter. Validate the suffix
        // here and stream only a bounded amount of data from the chosen file.
        final result = await FilePicker.platform.pickFiles(
          type: FileType.any,
          withData: false,
          withReadStream: true,
        );
        if (result == null || result.files.isEmpty || !current()) return;
        final file = result.files.single;
        final name = file.name.toLowerCase();
        if ((!name.endsWith('.lrc') && !name.endsWith('.txt')) ||
            file.size > ImportedLyrics.maxBytes) {
          throw const FormatException();
        }
        final chunks = file.readStream;
        final bytes = <int>[];
        if (chunks != null) {
          await for (final chunk in chunks) {
            if (bytes.length + chunk.length > ImportedLyrics.maxBytes) {
              throw const FormatException();
            }
            bytes.addAll(chunk);
          }
        } else if (file.bytes != null) {
          bytes.addAll(file.bytes!);
        }
        source = utf8.decode(bytes).trim();
        if (source.isEmpty || source.contains('\x00')) throw const FormatException();
        final lines = AudioPlayerService.parseLyrics(source);
        if (name.endsWith('.lrc') && !lines.any((line) => line.hasTimestamp)) {
          throw const FormatException();
        }
        excerpt = lines.map((line) => line.text).where((line) => line.isNotEmpty)
            .take(3).join('\n');
        if (excerpt.isEmpty) throw const FormatException();
      }
      if (!current()) return;
      final action = removing
          ? (ar ? 'استعادة المصدر' : 'Restore source')
          : (ar ? 'استيراد الكلمات' : 'Import lyrics');
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(action),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${track.title} · ${track.artist}'),
              if (excerpt != null) ...[
                const SizedBox(height: 12),
                Text(excerpt, maxLines: 4, overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 12),
              Text(removing
                  ? (ar ? 'ستُحذف نسخة التطبيق فقط ويعود المصدر السابق.'
                      : 'Remove the app copy and return to the previous source. Your original file stays untouched.')
                  : (ar ? 'تُحفظ نسخة محلية لهذه الأغنية فقط.'
                      : 'Save a local copy for this song only.')),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
          ],
        ),
      );
      if (accepted != true || !current()) return;
      if (removing) {
        await ImportedLyrics.remove(track);
      } else {
        await ImportedLyrics.save(track, source!);
      }
      // The sheet may have closed while storage was writing.
      final now = player.currentTrack;
      if (now != null && now.id.trim().isNotEmpty && ImportedLyrics.key(now) == key) {
        await player.reloadLyricsWithProvider(player.preferredLyricsAddonId);
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is FormatException
          ? (ar ? 'اختر ملف LRC أو TXT بترميز UTF-8 حتى 512 كيلوبايت.'
              : 'Choose a valid UTF-8 LRC or TXT file up to 512 KB.')
          : (ar ? 'تعذّر تحديث الكلمات المحلية.' : 'Could not update local lyrics.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _editingImport = false);
    }
  }

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final addonService = context.watch<AddonService>();
    final player = context.watch<AudioPlayerService>();
    final lyricsAddons = addonService.installedAddons
        .where((a) => a.supportsLyrics && addonService.isAddonEnabled(a.id))
        .toList();
    final track = player.currentTrack;
    final localLyrics = ImportedLyrics.has(track);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final selectedProviderId = player.preferredLyricsAddonId;
    final selectedLabel = selectedProviderId == null
        ? 'Auto'
        : (lyricsAddons
                .where((a) => a.id == selectedProviderId)
                .map((a) => addonService.displayNameFor(a))
                .firstOrNull ??
            'Auto');
    final isMonolith = settings.uiStyle == AppUiStyle.monolith;
    final pillRadius = BorderRadius.circular(isMonolith ? 0 : 20);
    final actionRadius = BorderRadius.circular(isMonolith ? 0 : 18);
    final fg =
        (widget.isDark ? Colors.white : Colors.black).withValues(alpha: 0.72);
    final bg =
        (widget.isDark ? Colors.white : Colors.black).withValues(alpha: 0.06);
    final primary = Theme.of(context).colorScheme.primary;
    final syncColor = widget.isDark
        ? Color.lerp(primary, Colors.white, .6)!
        : Color.lerp(Theme.of(context).colorScheme.primary, Colors.black, .72)!;
    final syncLabel = player.lyrics.any((line) => line.hasWordSync)
        ? 'Word sync'
        : player.lyrics.any((line) => line.hasTimestamp)
            ? 'Line sync'
            : 'Plain lyrics';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 4),
      child: Row(
        children: [
          Text(
            'Lyrics',
            style: TextStyle(
              fontFamily: settings.uiStyle == AppUiStyle.mornye
                  ? 'Google Sans Flex'
                  : null,
              color: widget.isDark ? Colors.white : Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (settings.karaokeLyrics && player.lyrics.isNotEmpty) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(syncLabel,
                  style: TextStyle(
                      color: syncColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ],
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_expanded) ...[
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.onFind != null)
                                IconButton(
                                  tooltip: ar ? 'بحث في الكلمات' : 'Find in lyrics',
                                  icon: Icon(Icons.search, color: fg),
                                  onPressed: widget.onFind,
                                ),
                              if (track != null && localLyrics)
                                IconButton(
                                  tooltip: ar ? 'تعديل الكلمات' : 'Edit lyrics',
                                  icon: Icon(Icons.edit_outlined, color: fg),
                                  onPressed: _editingImport ? null :
                                      () => _openEditor(player, track),
                                ),
                              if (track != null && track.id.trim().isNotEmpty)
                                TextButton.icon(
                                  onPressed: _editingImport ? null :
                                      () => _editLyrics(player, track),
                                  icon: Icon(localLyrics ? Icons.restore : Icons.file_open_outlined,
                                      size: 18, color: fg),
                                  label: Text(localLyrics
                                      ? (ar ? 'استعادة المصدر' : 'Restore source')
                                      : (ar ? 'استيراد LRC / TXT' : 'Import LRC / TXT'),
                                      style: TextStyle(color: fg)),
                                ),
                              if (!localLyrics && lyricsAddons.isNotEmpty) ...[
                                _OverlayDropdownPill<String>(
                                  tooltip: 'Lyrics provider',
                                  label: selectedLabel,
                                  isActive: selectedProviderId != null,
                                  isDark: widget.isDark,
                                  fg: fg,
                                  bg: bg,
                                  selectedValue:
                                      selectedProviderId ?? '__auto__',
                                  items: [
                                    (
                                      value: '__auto__',
                                      label: 'Auto (Priority)'
                                    ),
                                    for (final addon in lyricsAddons)
                                      (
                                        value: addon.id,
                                        label:
                                            addonService.displayNameFor(addon),
                                      ),
                                  ],
                                  onSelected: (val) =>
                                      player.reloadLyricsWithProvider(
                                          val == '__auto__' ? null : val),
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (!localLyrics)
                              // Transliteration dropdown (Original / Romanised / Devanagari)
                              _OverlayDropdownPill<String>(
                                tooltip: 'Transliteration',
                                label: LyricsScriptService.shortLabelFor(
                                    settings.lyricsScriptMode),
                                isActive:
                                    settings.lyricsScriptMode != 'original',
                                isDark: widget.isDark,
                                fg: fg,
                                bg: bg,
                                loading: widget.scriptLoading,
                                selectedValue: settings.lyricsScriptMode,
                                items: [
                                  for (final m in LyricsScriptService.modes)
                                    (value: m.id, label: m.label),
                                ],
                                onSelected: settings.setLyricsScriptMode,
                              ),
                              if (!localLyrics && settings.lyricsScriptMode != 'original') ...[
                                const SizedBox(width: 6),
                                Tooltip(
                                  message: settings.lyricsDualScript
                                      ? 'Side-by-side original + transliteration: On'
                                      : 'Side-by-side original + transliteration: Off',
                                  child: InkWell(
                                    borderRadius: pillRadius,
                                    onTap: () => settings.setLyricsDualScript(
                                        !settings.lyricsDualScript),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: settings.lyricsDualScript
                                            ? primary.withValues(alpha: 0.18)
                                            : bg,
                                        borderRadius: pillRadius,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.view_agenda_outlined,
                                            size: 14,
                                            color: settings.lyricsDualScript
                                                ? primary
                                                : fg,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Dual',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: settings.lyricsDualScript
                                                  ? primary
                                                  : fg,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 6),
                              // The legacy lyrics style still has its manual word-sync toggle.
                              if (!settings.karaokeLyrics)
                                Tooltip(
                                  message: settings.wordSyncedLyrics
                                      ? 'Word-synced lyrics: On'
                                      : 'Word-synced lyrics: Off',
                                  child: InkWell(
                                    borderRadius: pillRadius,
                                    onTap: () => settings.setWordSyncedLyrics(
                                        !settings.wordSyncedLyrics),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: settings.wordSyncedLyrics
                                            ? primary.withValues(alpha: 0.18)
                                            : bg,
                                        borderRadius: pillRadius,
                                      ),
                                      child: Icon(
                                        settings.uiStyle == AppUiStyle.aurora
                                            ? Broken.subtitle
                                            : settings.uiStyle ==
                                                    AppUiStyle.mornye
                                                ? CupertinoIcons.captions_bubble
                                                : Icons.subtitles_rounded,
                                        size: 16,
                                        color: settings.wordSyncedLyrics
                                            ? primary
                                            : fg,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        ),
                      ),
                    ],
                    // Stylised arrow toggle
                    Tooltip(
                      message:
                          _expanded ? 'Hide lyrics options' : 'Lyrics options',
                      child: InkWell(
                        borderRadius: actionRadius,
                        onTap: () => setState(() => _expanded = !_expanded),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: _expanded
                                ? primary.withValues(alpha: 0.16)
                                : bg,
                            borderRadius: actionRadius,
                            border: Border.all(
                              color: _expanded
                                  ? primary.withValues(alpha: 0.35)
                                  : (widget.isDark
                                          ? Colors.white
                                          : Colors.black)
                                      .withValues(alpha: 0.10),
                            ),
                          ),
                          child: AnimatedRotation(
                            turns: _expanded ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              Icons.keyboard_double_arrow_left_rounded,
                              size: 16,
                              color: _expanded ? primary : fg,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.onShareCard != null) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Share Lyrics Card',
              child: InkWell(
                onTap: widget.onShareCard,
                borderRadius: actionRadius,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.16),
                    borderRadius: actionRadius,
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.ios_share_rounded,
                        size: 13.5,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Card',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (widget.onClose != null) ...[
            const SizedBox(width: 6),
            IconButton(
              icon: Icon(
                  settings.uiStyle == AppUiStyle.mornye
                      ? CupertinoIcons.xmark
                      : Icons.close_rounded,
                  size: 20),
              color: fg,
              tooltip: 'Close Lyrics (Esc)',
              onPressed: widget.onClose,
            ),
          ],
        ],
      ),
    );
  }
}

class _OverlayDropdownPill<T> extends StatefulWidget {
  final String tooltip;
  final String label;
  final bool isActive;
  final bool isDark;
  final Color fg;
  final Color bg;
  final bool loading;
  final T selectedValue;
  final List<({T value, String label})> items;
  final ValueChanged<T> onSelected;

  const _OverlayDropdownPill({
    required this.tooltip,
    required this.label,
    required this.isActive,
    required this.isDark,
    required this.fg,
    required this.bg,
    this.loading = false,
    required this.selectedValue,
    required this.items,
    required this.onSelected,
  });

  @override
  State<_OverlayDropdownPill<T>> createState() =>
      _OverlayDropdownPillState<T>();
}

class _OverlayDropdownPillState<T> extends State<_OverlayDropdownPill<T>> {
  OverlayEntry? _menuEntry;

  void _closeMenu() {
    _menuEntry?.remove();
    _menuEntry = null;
  }

  void _openMenu() {
    _closeMenu();
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final overlay = Overlay.of(context, rootOverlay: true);
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;
    final screen = MediaQuery.sizeOf(context);
    final primary = Theme.of(context).colorScheme.primary;
    final menuBg = widget.isDark ? const Color(0xFF1E1F26) : Colors.white;
    final textColor = widget.isDark ? Colors.white : Colors.black87;

    const menuWidth = 190.0;
    final left = (offset.dx + size.width - menuWidth)
        .clamp(8.0, (screen.width - menuWidth - 8.0).clamp(8.0, screen.width));
    final estimatedHeight = widget.items.length * 40.0 + 12.0;
    final showAbove =
        offset.dy + size.height + estimatedHeight + 12 > screen.height;
    final top = showAbove
        ? (offset.dy - estimatedHeight - 6).clamp(8.0, screen.height)
        : offset.dy + size.height + 6;

    _menuEntry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeMenu,
            ),
          ),
          Positioned(
            left: left,
            top: top,
            width: menuWidth,
            child: Material(
              elevation: 10,
              color: menuBg,
              borderRadius: BorderRadius.circular(
                  context.read<SettingsService>().uiStyle == AppUiStyle.monolith
                      ? 0
                      : 14),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in widget.items)
                      InkWell(
                        onTap: () {
                          _closeMenu();
                          widget.onSelected(item.value);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              if (widget.selectedValue == item.value)
                                Icon(Icons.check_rounded,
                                    size: 16, color: primary)
                              else
                                const SizedBox(width: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight:
                                        widget.selectedValue == item.value
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(_menuEntry!);
  }

  @override
  void dispose() {
    _closeMenu();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isMonolith =
        context.watch<SettingsService>().uiStyle == AppUiStyle.monolith;
    final chipRadius = BorderRadius.circular(isMonolith ? 0 : 20);
    return Tooltip(
      message: widget.tooltip,
      child: InkWell(
        borderRadius: chipRadius,
        onTap: _openMenu,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color:
                widget.isActive ? primary.withValues(alpha: 0.16) : widget.bg,
            borderRadius: chipRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.loading) ...[
                SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: widget.isActive ? primary : widget.fg,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 16,
                color: widget.isActive ? primary : widget.fg,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordSyncedLine extends StatelessWidget {
  final LyricLine line;
  final List<String>? displayWords;
  final Duration position;
  final TextAlign textAlign;
  final TextStyle style;
  final Color activeColor;
  final Color dimmedColor;

  const _WordSyncedLine({
    required this.line,
    this.displayWords,
    required this.position,
    required this.textAlign,
    required this.style,
    required this.activeColor,
    required this.dimmedColor,
  });

  @override
  Widget build(BuildContext context) {
    final posMs = position.inMilliseconds;
    final children = <Widget>[];

    for (var i = 0; i < line.words.length; i++) {
      final word = line.words[i];
      final wordText = (displayWords != null &&
              i < displayWords!.length &&
              displayWords![i].trim().isNotEmpty)
          ? displayWords![i]
          : word.text;
      final startMs = word.start.inMilliseconds;
      final endMs = word.end?.inMilliseconds ?? (startMs + 400);

      if (posMs < startMs) {
        children.add(Text(
          wordText,
          style: style.copyWith(color: dimmedColor),
        ));
      } else if (posMs >= endMs || endMs <= startMs) {
        children.add(Text(
          wordText,
          style: style.copyWith(color: activeColor),
        ));
      } else {
        final t = ((posMs - startMs) / (endMs - startMs)).clamp(0.0, 1.0);
        final softEdge = (t + 0.14).clamp(0.0, 1.0);
        children.add(
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: [activeColor, activeColor, dimmedColor, dimmedColor],
              stops: [0.0, t, softEdge, 1.0],
            ).createShader(bounds),
            child: Text(
              wordText,
              style: style.copyWith(color: Colors.white),
            ),
          ),
        );
      }
    }

    return Wrap(
      alignment: textAlign == TextAlign.center
          ? WrapAlignment.center
          : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 2,
      children: children,
    );
  }
}
