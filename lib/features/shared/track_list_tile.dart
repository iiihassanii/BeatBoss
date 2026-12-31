import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';
import 'universal_image.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/amoled_theme.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/monochrome_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/services/local_library_service.dart';

import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/models/models.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/beatboss_haptics.dart';
import '../../core/services/addon_service.dart';
import 'marquee_text.dart';
import 'track_menu.dart';
import '../player/styles/liquid_players.dart' show showLiquidExpandedPlayer;
import '../player/widgets/now_playing_cover_reveal.dart';

/// Reusable Track List Tile - used across search, library, favourites
class TrackListTile extends StatelessWidget {
  final Track track;
  final List<Track> tracks;
  final int index;
  final String? libraryId;
  final VoidCallback? onRemove;

  /// Replaces what tapping the row (or its play button) does when this track
  /// isn't the current one. By default it plays just this track.
  final VoidCallback? onPlay;

  const TrackListTile({
    super.key,
    required this.track,
    required this.tracks,
    required this.index,
    this.libraryId,
    this.onRemove,
    this.onPlay,
    this.removeLabel,
    this.showInfoText = false,
    this.liquidPlaylistRow = false,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onToggleSelect,
  });

  final String? removeLabel;
  final bool showInfoText;
  final bool liquidPlaylistRow;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelect;

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final playerState =
        context.select<AudioPlayerService, ({bool isCurrent, bool isPlaying})>(
      (p) {
        final isCur = p.currentTrack?.id == track.id;
        return (isCurrent: isCur, isPlaying: isCur && p.isPlaying);
      },
    );
    final uiSettings = context.select<
        SettingsService,
        ({
          bool isDark,
          bool compact,
          double cardRadius,
          bool showArt,
          bool showBadges,
          AppUiStyle uiStyle,
        })>(
      (s) => (
        isDark: s.isDarkMode,
        compact: s.compactTrackList,
        cardRadius: s.cardRadius,
        showArt: s.showTrackArtInLists,
        showBadges: s.showQualityBadges,
        uiStyle: s.uiStyle,
      ),
    );
    final localLibrary = context.read<LocalLibraryService>();
    final isDark = uiSettings.isDark;
    final uiStyle = uiSettings.uiStyle;
    final s = AppStrings.of(context);

    final isCurrentTrack = playerState.isCurrent;
    final isPlaying = playerState.isPlaying;
    final isCompact = uiSettings.compact;
    final isFirst = index == 0;
    final isLast = tracks.isEmpty || index >= tracks.length - 1;
    final effectiveRadius = switch (uiStyle) {
      AppUiStyle.aurora || AppUiStyle.liquid => 16.0,
      AppUiStyle.mornye => 12.0,
      AppUiStyle.monolith => 0.0,
      AppUiStyle.retroAnalog => 6.0,
      AppUiStyle.cyberpunk => 2.0,
      AppUiStyle.amoledBlack => AmoledTheme.radius,
      AppUiStyle.monochrome => MonochromeTheme.radius,
      AppUiStyle.softTouch => 16.0,
      AppUiStyle.soft3d => 14.0,
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop ||
      AppUiStyle.beatboss =>
        uiSettings.cardRadius,
    };
    final r = Radius.circular(effectiveRadius);
    final tileRadius = isCompact
        ? BorderRadius.vertical(
            top: isFirst ? r : Radius.zero,
            bottom: isLast ? r : Radius.zero,
          )
        : BorderRadius.circular(effectiveRadius);

    void handleTap() {
      if (isSelectionMode) {
        onToggleSelect?.call();
        return;
      }
      if (isCurrentTrack) {
        player.togglePlayPause();
      } else {
        (onPlay ?? () => player.playSingleTrack(track))();
      }
    }

    final artwork = isSelectionMode
        ? Checkbox(
            value: isSelected,
            activeColor: AppTheme.primaryGreen,
            checkColor: Colors.black,
            onChanged: (_) => onToggleSelect?.call(),
          )
        : (uiSettings.showArt
            ? Stack(
                children: [
                  _buildLeading(
                    track,
                    size: isCompact
                        ? 38
                        : (uiStyle == AppUiStyle.monolith ? 44 : 50),
                    radius: uiStyle == AppUiStyle.monolith
                        ? 0
                        : (uiStyle == AppUiStyle.liquid ? 10 : 6),
                  ),
                  if (isPlaying)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          borderRadius: BorderRadius.circular(
                            uiStyle == AppUiStyle.monolith
                                ? 0
                                : (uiStyle == AppUiStyle.liquid ? 10 : 6),
                          ),
                        ),
                        child: Center(
                          child: _MusicVisualizer(
                            color: Colors.white,
                            size: isCompact ? 16 : 20,
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : (isPlaying
                ? const SizedBox(
                    width: 28,
                    child: Center(
                      child: _MusicVisualizer(color: Colors.white, size: 20),
                    ),
                  )
                : null));

    final coverKey = GlobalKey();
    final opensNowPlaying = !isSelectionMode &&
        uiSettings.showArt &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android) &&
        uiStyle == AppUiStyle.liquid;
    final leadingWidget = !opensNowPlaying
        ? artwork
        : GestureDetector(
            key: coverKey,
            onTap: () {
              final origin = NowPlayingCoverOrigin.capture(
                  coverKey.currentContext, track.id, 10);
              if (player.currentTrack?.id == track.id) {
                showLiquidExpandedPlayer(context, origin: origin);
                return;
              }
              final route = ModalRoute.of(context);
              final ready = Completer<bool>();
              void onTrackChanged() {
                if (!ready.isCompleted && player.currentTrack?.id == track.id)
                  ready.complete(true);
              }

              player.addListener(onTrackChanged);
              try {
                handleTap();
                onTrackChanged();
              } catch (_) {
                player.removeListener(onTrackChanged);
                rethrow;
              }
              unawaited(ready.future
                  .timeout(const Duration(seconds: 2), onTimeout: () => false)
                  .whenComplete(() => player.removeListener(onTrackChanged))
                  .then((found) {
                if (found &&
                    context.mounted &&
                    (route?.isCurrent ?? true) &&
                    player.currentTrack?.id == track.id) {
                  showLiquidExpandedPlayer(context, origin: origin);
                }
              }));
            },
            child: Semantics(
                label: 'Open Now Playing for ${track.title}',
                button: true,
                child: artwork),
          );

    final tileContent = Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            dense: isCompact,
            visualDensity: isCompact ? const VisualDensity(vertical: -2) : null,
            contentPadding: EdgeInsets.symmetric(
                horizontal: 12, vertical: isCompact ? 0 : 4),
            leading: leadingWidget,
            title: Row(
              children: [
                Expanded(
                  child: MarqueeText(
                    uiStyle == AppUiStyle.monolith
                        ? track.title.toUpperCase()
                        : track.title,
                    style: uiStyle == AppUiStyle.monolith
                        ? MonolithTheme.displayStyle(
                            isDark: isDark,
                            fontSize: 14,
                            letterSpacing: 0.5,
                            color: isCurrentTrack
                                ? Theme.of(context).colorScheme.primary
                                : (isDark ? Colors.white : Colors.black87),
                          )
                        : TextStyle(
                            fontWeight: isCurrentTrack
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isCurrentTrack && !liquidPlaylistRow
                                ? AppTheme.primaryGreen
                                : (isDark ? Colors.white : Colors.black87),
                          ),
                  ),
                ),
                if (uiSettings.showBadges && track.isHiRes) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Hi-Res',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        )),
                  ),
                ],
              ],
            ),
            subtitle: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: MarqueeText(
                    uiStyle == AppUiStyle.monolith
                        ? track.artist.toUpperCase()
                        : track.artist,
                    style: uiStyle == AppUiStyle.monolith
                        ? MonolithTheme.monoStyle(
                            isDark: isDark,
                            fontSize: 11,
                            color: isCurrentTrack
                                ? Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.75)
                                : MonolithTheme.mutedText(isDark),
                          )
                        : TextStyle(
                            color: isCurrentTrack && !liquidPlaylistRow
                                ? AppTheme.primaryGreen.withValues(alpha: 0.7)
                                : (isDark ? Colors.white54 : Colors.black54),
                          ),
                  ),
                ),
                if (showInfoText &&
                    track.infoText != null &&
                    track.infoText!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : Colors.black12,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        track.infoText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white54 : Colors.black54,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (uiStyle == AppUiStyle.monolith)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: Theme.of(context).colorScheme.primary,
                      child: InkWell(
                        onTap: () {
                          if (isCurrentTrack) {
                            player.togglePlayPause();
                          } else {
                            (onPlay ?? () => player.playSingleTrack(track))();
                          }
                        },
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.black,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  IconButton(
                    icon: Icon(
                      liquidPlaylistRow
                          ? (isPlaying
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill)
                          : (isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_fill),
                      color: liquidPlaylistRow
                          ? Theme.of(context).colorScheme.onSurface
                          : AppTheme.primaryGreen,
                      size: liquidPlaylistRow ? 16 : null,
                    ),
                    iconSize: 24,
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () {
                      if (isCurrentTrack) {
                        player.togglePlayPause();
                      } else {
                        (onPlay ?? () => player.playSingleTrack(track))();
                      }
                    },
                    tooltip: isPlaying ? s.pauseLabel : s.playLabel,
                  ),
                _buildDownloadButton(context, track),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: uiStyle == AppUiStyle.liquid
                      ? IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          icon: Icon(
                            CupertinoIcons.ellipsis,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                          tooltip: MaterialLocalizations.of(context)
                              .moreButtonTooltip,
                          onPressed: () => _showLiquidTrackMenuSheet(
                              context, localLibrary, isDark),
                        )
                      : PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          icon: Icon(Icons.more_vert,
                              color: isDark ? Colors.white54 : Colors.black45),
                          onSelected: (value) =>
                              _handleMenuAction(context, value),
                          itemBuilder: (ctx) {
                            final menuStrings = AppStrings.of(ctx);
                            return [
                              ...trackMenuItems(
                                  includeDownload: false, strings: menuStrings),
                              PopupMenuItem(
                                  value: localLibrary.isFavourite(track.id)
                                      ? 'unlike'
                                      : 'like',
                                  child: Text(localLibrary.isFavourite(track.id)
                                      ? menuStrings.unlikeRemove
                                      : menuStrings.likeTrack)),
                              if (onRemove != null)
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(
                                      removeLabel ??
                                          menuStrings.removeFromLibrary,
                                      style:
                                          const TextStyle(color: Colors.red)),
                                ),
                            ];
                          },
                        ),
                ),
              ],
            ),
            onTap: handleTap,
          ),
          if (isCompact && !isLast)
            Divider(
              height: 0.5,
              thickness: 0.5,
              indent: 12,
              endIndent: 12,
              color: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.06),
            ),
        ],
      ),
    );

    final tile = GestureDetector(
      onSecondaryTapUp: (details) =>
          _showContextMenu(context, details.globalPosition, localLibrary),
      child: uiStyle == AppUiStyle.liquid
          ? Padding(
              padding: EdgeInsets.symmetric(vertical: isCompact ? 0 : 4),
              child: LiquidGlassTheme.glassSurface(
                radius: isCompact ? 0.0 : effectiveRadius,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primaryGreen.withValues(alpha: 0.14)
                        : isCurrentTrack
                            ? (isDark
                                ? Colors.white.withValues(
                                    alpha: liquidPlaylistRow ? 0.04 : 0.08)
                                : Colors.black.withValues(alpha: 0.05))
                            : Colors.transparent,
                    borderRadius: tileRadius,
                    border: isSelected
                        ? Border.all(color: AppTheme.primaryGreen, width: 1.2)
                        : isCurrentTrack
                            ? Border.all(
                                color: (liquidPlaylistRow
                                        ? Theme.of(context).colorScheme.primary
                                        : AppTheme.primaryGreen)
                                    .withValues(
                                        alpha: liquidPlaylistRow ? 0.23 : 0.35),
                                width: 1)
                            : null,
                  ),
                  child: tileContent,
                ),
              ),
            )
          : Container(
              margin: EdgeInsets.symmetric(
                  vertical:
                      (isCompact || uiStyle == AppUiStyle.mornye) ? 0 : 4),
              decoration: uiStyle == AppUiStyle.mornye
                  ? BoxDecoration(
                      color: isSelected
                          ? Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.12)
                          : isCurrentTrack
                              ? (isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.black.withValues(alpha: 0.04))
                              : Colors.transparent,
                      border: Border(
                        bottom: BorderSide(
                          color: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: isDark ? 0.08 : 0.07),
                          width: 0.5,
                        ),
                      ),
                    )
                  : BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryGreen.withValues(alpha: 0.14)
                          : isCurrentTrack
                              ? (isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.05))
                              : (uiStyle == AppUiStyle.aurora
                                  ? Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh
                                  : AppTheme.cardBackground(isDark, uiStyle)),
                      borderRadius: tileRadius,
                      border: isSelected
                          ? Border.all(color: AppTheme.primaryGreen, width: 1.2)
                          : isCurrentTrack
                              ? Border.all(
                                  color: AppTheme.primaryGreen
                                      .withValues(alpha: 0.3),
                                  width: 1)
                              : uiStyle == AppUiStyle.monolith
                                  ? Border.all(
                                      color: MonolithTheme.border(isDark),
                                      width: 1)
                                  : null,
                    ),
              child: tileContent,
            ),
    );
    final canSwipe = !isSelectionMode &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);
    if (!canSwipe) return RepaintBoundary(child: tile);
    final scheme = Theme.of(context).colorScheme;
    final like = _TrackSwipeHint(
      alignment: Alignment.centerLeft,
      icon: CupertinoIcons.heart_fill,
      label: s.likeTrack,
      color: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
      radius: tileRadius,
    );
    final playlist = _TrackSwipeHint(
      alignment: Alignment.centerRight,
      icon: CupertinoIcons.music_note_list,
      label: s.addToLibrary,
      color: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
      radius: tileRadius,
    );
    return RepaintBoundary(
        child: _TrackSwipeActions(
      key: ValueKey(('swipe-track', track.id)),
      rightHint: like,
      leftHint: playlist,
      onRight: () async {
        // A right swipe is an idempotent like, never an unlike.
        BeatBossHaptics.tap(context.read<SettingsService>());
        if (localLibrary.isFavourite(track.id)) return;
        await localLibrary.toggleFavourite(track,
            addonService: context.read<AddonService?>());
        if (context.mounted && localLibrary.isFavourite(track.id)) {
          AppToast.show(context, s.addedToLikedSongs);
        }
      },
      onLeft: () {
        BeatBossHaptics.tap(context.read<SettingsService>());
        return showAddToLibrarySheet(context, track);
      },
      child: tile,
    ));
  }

  Future<void> _showLiquidTrackMenuSheet(
    BuildContext context,
    LocalLibraryService localLibrary,
    bool isDark,
  ) {
    final s = AppStrings.of(context);
    final isFav = localLibrary.isFavourite(track.id);
    return GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.glass,
      bottomBorderRadius: 32,
      builder: (sheetCtx) {
        final textTheme = Theme.of(sheetCtx).textTheme;
        final actionText = textTheme.bodyLarge?.copyWith(
          color: isDark ? Colors.white : Colors.black87,
          decoration: TextDecoration.none,
        );
        return Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.76),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 4, 6, 12),
                      child: Row(
                        children: [
                          _buildLeading(track,
                              size: 46, radius: LiquidGlassTheme.radiusArtwork),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    decoration: TextDecoration.none,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    decoration: TextDecoration.none,
                                    color:
                                        isDark ? Colors.white70 : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    LiquidGlassTheme.glassSurface(
                      radius: LiquidGlassTheme.radiusLarge,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (liquidPlaylistRow)
                            Consumer<DownloadManagerService>(
                              builder: (_, downloads, __) {
                                final id = track.id;
                                final downloaded = downloads.isDownloaded(id);
                                final downloading = downloads.isDownloading(id);
                                final progress = downloading
                                    ? downloads.getProgress(id)
                                    : null;
                                return GlassListTile(
                                  titleStyle: actionText,
                                  leading: Icon(downloaded
                                      ? CupertinoIcons.check_mark_circled
                                      : CupertinoIcons.arrow_down_to_line),
                                  title: Text(downloaded
                                      ? s.downloadedLabel
                                      : s.downloadLabel),
                                  trailing: downloading
                                      ? SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            value: progress == null
                                                ? null
                                                : (progress / 100)
                                                    .clamp(0.0, 1.0),
                                          ),
                                        )
                                      : null,
                                  onTap: downloaded || downloading
                                      ? null
                                      : () {
                                          Navigator.pop(sheetCtx);
                                          downloadTrackWithFeedback(
                                              context, track);
                                        },
                                );
                              },
                            ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: const Icon(Icons.queue_music),
                            title: Text(s.addToQueue),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(
                                  context, TrackMenuAction.addQueue);
                            },
                          ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: const Icon(Icons.playlist_play),
                            title: Text(s.playNext),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(
                                  context, TrackMenuAction.playNext);
                            },
                          ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: const Icon(Icons.radio),
                            title: Text(s.startRadio),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(
                                  context, TrackMenuAction.startRadio);
                            },
                          ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: const Icon(Icons.library_add),
                            title: Text(s.addToLibrary),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(
                                  context, TrackMenuAction.addLibrary);
                            },
                          ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: const Icon(Icons.cast_rounded),
                            title: Text(s.castLabel),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(context, TrackMenuAction.cast);
                            },
                          ),
                          GlassListTile(
                            titleStyle: actionText,
                            leading: Icon(isFav
                                ? CupertinoIcons.heart_slash
                                : CupertinoIcons.heart),
                            title: Text(isFav ? s.unlikeRemove : s.likeTrack),
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              _handleMenuAction(
                                  context, isFav ? 'unlike' : 'like');
                            },
                          ),
                          if (onRemove != null)
                            GlassListTile(
                              titleStyle: actionText,
                              leading: const Icon(CupertinoIcons.trash,
                                  color: Colors.red),
                              title: Text(
                                removeLabel ?? s.removeFromLibrary,
                                style: const TextStyle(color: Colors.red),
                              ),
                              onTap: () {
                                Navigator.pop(sheetCtx);
                                _handleMenuAction(context, 'remove');
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showContextMenu(BuildContext context, Offset globalPosition,
      LocalLibraryService localLibrary) async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final s = AppStrings.of(context);
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
      Offset.zero & overlay.size,
    );
    final selected = await showMenu<String>(
      context: context,
      position: position,
      items: [
        ...trackMenuItems(includeDownload: true, strings: s),
        PopupMenuItem(
          value: localLibrary.isFavourite(track.id) ? 'unlike' : 'like',
          child: Text(localLibrary.isFavourite(track.id)
              ? s.unlikeRemove
              : s.likeTrack),
        ),
        if (onRemove != null)
          PopupMenuItem(
            value: 'remove',
            child: Text(removeLabel ?? s.removeFromLibrary,
                style: const TextStyle(color: Colors.red)),
          ),
      ],
    );
    if (selected != null && context.mounted) {
      _handleMenuAction(context, selected);
    }
  }

  // ... (existing helper methods remain the same)
  Widget _buildLeading(Track track, {double size = 50, double radius = 6}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.grey[800],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: track.albumCover != null && track.albumCover!.isNotEmpty
            ? Builder(
                builder: (ctx) => AppArtworkImage(
                  imageUrl: track.albumCover!,
                  fit: BoxFit.cover,
                  memCacheWidth:
                      (size * MediaQuery.devicePixelRatioOf(ctx)).round(),
                  errorWidget: (_, __, ___) => const Icon(Icons.music_note),
                ),
              )
            : Icon(
                Icons.music_note,
                color: Colors.white54,
                size: size <= 40 ? 18 : 24,
              ),
      ),
    );
  }

  Widget _buildDownloadButton(BuildContext context, Track track) {
    final trackId = track.id.toString();
    final dlState = context.select<DownloadManagerService,
        ({bool isDownloaded, bool isDownloading, double? progress})>(
      (dm) {
        final downloading = dm.isDownloading(trackId);
        return (
          isDownloaded: dm.isDownloaded(trackId),
          isDownloading: downloading,
          progress: downloading ? dm.getProgress(trackId) : null,
        );
      },
    );
    final isDownloaded = dlState.isDownloaded;
    final isDownloading = dlState.isDownloading;
    final isDark = context.select<SettingsService, bool>((s) => s.isDarkMode);

    if (liquidPlaylistRow && isDownloaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Tooltip(
          message: AppStrings.of(context).downloadedLabel,
          child: Icon(CupertinoIcons.check_mark_circled,
              size: 17, color: Theme.of(context).colorScheme.primary),
        ),
      );
    }
    // Keep the action in the overflow for Liquid Glass playlist rows, while
    // showing status without reopening the menu.
    if (liquidPlaylistRow && !isDownloading) {
      return const SizedBox.shrink();
    }

    if (isDownloaded) {
      return IconButton(
        icon: Icon(Icons.check_circle, color: AppTheme.primaryGreen),
        iconSize: 20,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
        onPressed: () {}, // Already downloaded
        tooltip: AppStrings.of(context).downloadedLabel,
      );
    } else if (isDownloading) {
      final progress = dlState.progress;
      return Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: progress != null ? progress / 100 : null,
              strokeWidth: 3,
              backgroundColor: isDark ? Colors.white10 : Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
            ),
            if (progress != null)
              Text(
                '${progress.toInt()}',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
          ],
        ),
      );
    } else {
      return IconButton(
        icon: Icon(Icons.download_rounded,
            color: isDark ? Colors.white54 : Colors.black45),
        iconSize: 20,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
        onPressed: () => downloadTrackWithFeedback(context, track),
        tooltip: AppStrings.of(context).downloadLabel,
      );
    }
  }

  void _handleMenuAction(BuildContext context, String action) {
    if (handleTrackMenuAction(context, track, action)) return;
    final localLibrary = context.read<LocalLibraryService>();
    final s = AppStrings.of(context);

    switch (action) {
      case 'like':
      case 'unlike':
        localLibrary.toggleFavourite(track).then((_) {
          if (context.mounted) {
            final isFav = localLibrary.isFavourite(track.id);
            AppToast.show(
              context,
              isFav ? s.addedToLikedSongs : s.removedFromLikedSongs,
            );
          }
        });
        break;
      case 'remove':
        onRemove?.call();
        break;
    }
  }
}

/// A track never leaves the list: the gesture reveals an action, then recenters.
class _TrackSwipeActions extends StatefulWidget {
  const _TrackSwipeActions(
      {super.key,
      required this.rightHint,
      required this.leftHint,
      required this.onRight,
      required this.onLeft,
      required this.child});

  final Widget rightHint;
  final Widget leftHint;
  final Future<void> Function() onRight;
  final Future<void> Function() onLeft;
  final Widget child;

  @override
  State<_TrackSwipeActions> createState() => _TrackSwipeActionsState();
}

class _TrackSwipeActionsState extends State<_TrackSwipeActions> {
  double _dx = 0;
  bool _dragging = false;
  bool _acting = false;

  Future<void> _finish({bool canceled = false}) async {
    final dx = _dx;
    setState(() {
      _dragging = false;
      _dx = 0;
    });
    if (canceled || _acting || dx.abs() < 65) return;
    _acting = true;
    try {
      await (dx > 0 ? widget.onRight() : widget.onLeft());
    } finally {
      _acting = false;
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (_) {
          if (!_acting) setState(() => _dragging = true);
        },
        onHorizontalDragUpdate: (d) {
          if (_dragging)
            setState(() => _dx = (_dx + d.delta.dx).clamp(-122.0, 122.0));
        },
        onHorizontalDragEnd: (_) => _finish(),
        onHorizontalDragCancel: () => _finish(canceled: true),
        child: TweenAnimationBuilder<double>(
          duration: _dragging || MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 155),
          curve: Curves.easeOutCubic,
          tween: Tween(end: _dx),
          child: widget.child,
          builder: (context, dx, child) => ClipRect(
              child: Stack(children: [
            if (dx != 0)
              Positioned.fill(
                  child: ClipRect(
                clipper: _SwipeRevealClipper(dx),
                child: dx > 0 ? widget.rightHint : widget.leftHint,
              )),
            Transform.translate(offset: Offset(dx, 0), child: child),
          ])),
        ),
      );
}

class _SwipeRevealClipper extends CustomClipper<Rect> {
  const _SwipeRevealClipper(this.dx);
  final double dx;

  @override
  Rect getClip(Size size) => dx > 0
      ? Rect.fromLTRB(0, 0, dx.clamp(0.0, size.width), size.height)
      : Rect.fromLTRB(
          (size.width + dx).clamp(0.0, size.width), 0, size.width, size.height);

  @override
  bool shouldReclip(_SwipeRevealClipper oldClipper) => oldClipper.dx != dx;
}

class _TrackSwipeHint extends StatelessWidget {
  const _TrackSwipeHint(
      {required this.alignment,
      required this.icon,
      required this.label,
      required this.color,
      required this.foreground,
      required this.radius});

  final Alignment alignment;
  final IconData icon;
  final String label;
  final Color color;
  final Color foreground;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          alignment: alignment,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: color, borderRadius: radius),
          child: Row(
            textDirection: alignment == Alignment.centerLeft
                ? TextDirection.ltr
                : TextDirection.rtl,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: foreground, size: 22),
              const SizedBox(width: 8),
              Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: foreground, fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      );
}

class _MusicVisualizer extends StatefulWidget {
  final Color color;
  final double size;

  const _MusicVisualizer({required this.color, required this.size});

  @override
  State<_MusicVisualizer> createState() => _MusicVisualizerState();
}

class _MusicVisualizerState extends State<_MusicVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // Pre-calculated sine-like wave values for one period (0.0 to 1.0)
  // This avoids real-time math.sin calls for every bar on every frame.
  static const List<double> _waveData = [
    0.5,
    0.7,
    0.9,
    1.0,
    0.9,
    0.7,
    0.5,
    0.3,
    0.1,
    0.0,
    0.1,
    0.3
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
          milliseconds: 1200), // Slightly slower for smoother look
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.size,
        width: widget.size * 1.2,
        child: CustomPaint(
          painter: _MusicVisualizerPainter(
            animation: _controller,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _MusicVisualizerPainter extends CustomPainter {
  final Animation<double> animation;
  final Color color;

  _MusicVisualizerPainter({
    required this.animation,
    required this.color,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / 6;
    final gap = (size.width - barWidth * 4) / 5;
    final radius = const Radius.circular(2);
    final paint = Paint();
    final waveLen = _MusicVisualizerState._waveData.length;
    final phase = (animation.value * waveLen).floor();

    for (var i = 0; i < 4; i++) {
      final tableIndex = (phase + i * 3) % waveLen;
      final waveVal = _MusicVisualizerState._waveData[tableIndex];
      final baseFactor = 0.2 + (i % 3) * 0.1;
      final heightFactor = (baseFactor + waveVal * 0.7).clamp(0.2, 1.0);
      final barHeight = size.height * heightFactor;
      final left = gap + i * (barWidth + gap);
      final top = size.height - barHeight;

      paint.color = color.withOpacity(0.7 + (waveVal * 0.3));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, barWidth, barHeight),
          radius,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MusicVisualizerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.animation != animation;
}
