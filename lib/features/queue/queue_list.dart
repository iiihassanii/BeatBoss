import 'dart:async';

import '../shared/universal_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/monolith_theme.dart';
import '../../core/theme/liquid_theme.dart';
import 'package:silky_scroll/silky_scroll.dart';
import 'queue_widgets.dart';

/// The play queue as a reorderable list: drag the handle to move a song,
/// swipe a row to remove it. Songs autoplay added sit under their own label.
/// Shared by the mobile queue sheet and the desktop fullscreen player.
class QueueList extends StatefulWidget {
  /// Larger rows and a play button, for the desktop player.
  final bool large;
  final EdgeInsets padding;

  /// Shown above the rows, scrolling with them.
  final Widget? header;

  const QueueList({
    super.key,
    this.large = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 15),
    this.header,
  });

  @override
  State<QueueList> createState() => _QueueListState();
}

class _QueueListState extends State<QueueList> {
  Timer? _timeout;
  bool Function()? _restore;
  String? _notice;

  void _dismissNotice() {
    _timeout?.cancel();
    setState(() {
      _restore = null;
      _notice = null;
    });
  }

  void _remove(int id, String title) {
    if (!mounted) return;
    final restore = context.read<AudioPlayerService>().removeQueuedOccurrence(id);
    if (restore == null) return;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    _timeout?.cancel();
    setState(() {
      _restore = restore;
      _notice = arabic ? 'تمت إزالة $title' : 'Removed $title';
    });
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _timeout = Timer(const Duration(seconds: 6), _dismissNotice);
    }
  }

  void _undo() {
    final restore = _restore;
    if (restore == null) return;
    if (restore()) {
      _dismissNotice();
      return;
    }
    _timeout?.cancel();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _restore = null;
      _notice = arabic
          ? 'تغيّرت قائمة التشغيل، تعذّر التراجع.'
          : 'Queue changed. Could not undo.';
    });
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _timeout = Timer(const Duration(seconds: 4), _dismissNotice);
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final large = widget.large;
    final padding = widget.padding;
    final header = widget.header;
    final player = context.read<AudioPlayerService>();
    final queueState = context.select<
        AudioPlayerService,
        ({
          List<Track> queue,
          List<int> queueIds,
          int currentIndex,
          int? autoplayStart,
        })>(
      (p) => (
        queue: p.internalQueue,
        queueIds: p.queueIds,
        currentIndex: p.currentIndex,
        autoplayStart: p.autoplayStartIndex,
      ),
    );
    final scheme = Theme.of(context).colorScheme;
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final isMonolith = uiStyle == AppUiStyle.monolith;
    final isLiquid = uiStyle == AppUiStyle.liquid;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final queue = queueState.queue;
    final s = AppStrings.of(context);

    if (queue.isEmpty) {
      return Center(
        child: Text(
          s.queueIsEmpty,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: large ? 18 : null,
          ),
        ),
      );
    }

    final autoplayStart = queueState.autoplayStart;
    final rows = SilkyScroll(
      builder: (context, controller, physics, _) => ReorderableListView.builder(
        scrollController: controller,
        physics: physics,
        buildDefaultDragHandles: false,
        padding: padding,
        header: header,
        itemCount: queue.length,
        onReorder: (from, to) {
          // ReorderableListView reports a pre-removal insertion slot.
          final target = to > from ? to - 1 : to;
          if (target == from || from >= queueState.queueIds.length) return;
          final current = player.queueIds;
          final ids = queueState.queueIds;
          if (current.length != ids.length) return;
          for (var i = 0; i < current.length; i++) {
            if (current[i] != ids[i]) return;
          }
          player.reorderQueue(from, target);
        },
        itemBuilder: (context, index) {
          final track = queue[index];
          final entryId = index < queueState.queueIds.length
              ? queueState.queueIds[index]
              : index;
          final isPlaying = index == queueState.currentIndex;
          final knownOccurrence = index < queueState.queueIds.length;
          final gap = large ? 12.0 : 8.0;

          Widget tile = Container(
            decoration: BoxDecoration(
              color: isLiquid
                  ? null
                  : isMonolith
                      ? (isPlaying
                          ? scheme.primary.withValues(alpha: 0.14)
                          : MonolithTheme.cardBackground(isDark))
                      : (isPlaying
                          ? scheme.primary.withValues(alpha: 0.2)
                          : (large
                              ? scheme.onSurface.withValues(alpha: 0.08)
                              : null)),
              borderRadius:
                  BorderRadius.circular(isMonolith ? 0 : (large ? 16 : 12)),
              border: isMonolith
                  ? Border.all(
                      color: isPlaying
                          ? scheme.primary.withValues(alpha: 0.55)
                          : MonolithTheme.border(isDark),
                      width: 1,
                    )
                  : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(
                    horizontal: large ? 16 : 8, vertical: large ? 8 : 4),
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding:
                            const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                        child: Icon(Icons.drag_handle,
                            color: scheme.onSurfaceVariant),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(isMonolith ? 0 : 8),
                      child: SizedBox(
                        width: large ? 60 : 50,
                        height: large ? 60 : 50,
                        child: track.displayImage.isEmpty
                            ? ColoredBox(
                                color: scheme.surfaceContainerHighest,
                                child: Icon(Icons.music_note,
                                    color: scheme.onSurfaceVariant))
                            : AppArtworkImage(
                                imageUrl: track.displayImage,
                                fit: BoxFit.cover,
                                memCacheWidth: ((large ? 60 : 50) *
                                        MediaQuery.devicePixelRatioOf(context))
                                    .round(),
                                placeholder: (_, __) => Container(
                                    color: scheme.surfaceContainerHighest),
                                errorWidget: (_, __, ___) => Container(
                                  color: scheme.surfaceContainerHighest,
                                  child: Icon(Icons.music_note,
                                      color: scheme.onSurfaceVariant),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                title: Text(
                  track.title,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: isPlaying ? FontWeight.bold : FontWeight.w500,
                    fontSize: large ? 16 : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  track.artist,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLiquid && isPlaying)
                      Icon(Icons.graphic_eq_rounded,
                          color: scheme.onSurface, size: 18),
                    IconButton(
                      icon: Icon(isLiquid
                          ? Icons.remove_circle_outline_rounded
                          : Icons.remove_circle_outline),
                      color: isLiquid ? scheme.onSurfaceVariant : scheme.error,
                      tooltip: s.removeFromQueue,
                      onPressed: !knownOccurrence ? null : () {
                        if (!isPlaying) {
                          _remove(entryId, track.title);
                          return;
                        }
                        // Preserve the existing explicit skip/remove operation.
                        final now = player.currentIndex;
                        if (now >= 0 && now < player.queueIds.length &&
                            player.queueIds[now] == entryId) {
                          _dismissNotice();
                          player.removeFromQueue(now);
                        }
                      },
                    ),
                    if (large)
                      IconButton(
                        icon: const Icon(Icons.play_arrow),
                        color: scheme.primary,
                        tooltip: s.playLabel,
                        onPressed: () => player.playFromQueue(index),
                      ),
                  ],
                ),
                onTap: () => player.playFromQueue(index),
              ),
            ),
          );

          if (isLiquid) {
            tile = isPlaying
                ? LiquidGlassTheme.glassSurface(
                    radius: 16,
                    child: ColoredBox(
                        color: scheme.onSurface.withValues(alpha: .055),
                        child: tile),
                  )
                : LiquidGlassTheme.glassSurface(radius: 16, child: tile);
          }

          // The playing song can't be swiped away: removing it would skip it.
          final row = isPlaying || !knownOccurrence
              ? tile
              : Dismissible(
                  key: ValueKey('dismiss_$entryId'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    // The handler owns list mutation. If the occurrence has
                    // become current during the swipe, keep the row intact.
                    _remove(entryId, track.title);
                    return false;
                  },
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsetsDirectional.only(end: 20),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(large ? 16 : 12),
                    ),
                    child: Icon(Icons.delete_outline,
                        color: scheme.onErrorContainer),
                  ),
                  child: tile,
                );

          // Section labels travel with the first row of their section.
          return KeyedSubtree(
            key: ValueKey('queue_row_$entryId'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (index == 0 && autoplayStart != null)
                  QueueSectionLabel(s.queue),
                if (index == autoplayStart) const AutoplaySectionLabel(),
                Padding(padding: EdgeInsets.only(bottom: gap), child: row),
              ],
            ),
          );
        },
      ),
    );
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Column(children: [
      Expanded(child: rows),
      if (_notice != null)
        SafeArea(
          top: false,
          child: Material(
            color: scheme.inverseSurface,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
              child: Row(children: [
                Expanded(child: Semantics(
                  liveRegion: true,
                  child: Text(_notice!, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onInverseSurface)),
                )),
                if (_restore != null)
                  TextButton(
                    onPressed: _undo,
                    style: TextButton.styleFrom(foregroundColor: scheme.inversePrimary),
                    child: Text(arabic ? 'تراجع' : 'Undo'),
                  ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: Icon(Icons.close, color: scheme.onInverseSurface),
                  onPressed: _dismissNotice,
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}
