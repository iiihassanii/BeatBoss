import 'saved_queues.dart';
import 'dart:async';

import '../shared/universal_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/local_library_service.dart';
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
  Future<void> _savePlaylist(List<Track> snapshot, bool ar) async {
    var name = '';
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          scrollable: true,
          title: Text(ar ? 'حفظ الطابور كقائمة تشغيل' : 'Save queue as playlist'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ar ? 'كل الطابور بالترتيب، بما فيه التكرارات (${snapshot.length})'
                : 'Entire queue in order, including repeats (${snapshot.length})'),
            TextField(
              autofocus: true,
              maxLength: 100,
              decoration: InputDecoration(labelText: ar ? 'اسم القائمة' : 'Playlist name'),
              onChanged: (value) => refresh(() => name = value.trim()),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(onPressed: name.isEmpty ? null : () => Navigator.pop(ctx, name),
                child: Text(ar ? 'حفظ' : 'Save')),
          ],
        ),
      ),
    );
    if (!mounted || title == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<LocalLibraryService>().saveQueuePlaylist(title, snapshot);
      if (messenger.mounted) messenger.showSnackBar(SnackBar(
          content: Text(ar ? 'تم حفظ $title' : 'Saved $title')));
    } catch (_) {
      if (messenger.mounted) messenger.showSnackBar(SnackBar(
          content: Text(ar ? 'تعذّر حفظ القائمة' : 'Could not save playlist')));
    }
  }

  Timer? _timeout;
  bool Function()? _restore;
  String? _notice;
  Set<int>? _selection;

  void _toggle(int id) {
    final selection = _selection;
    if (selection == null) return;
    setState(() {
      if (!selection.add(id)) selection.remove(id);
    });
  }

  void _removeSelected(Set<int> ids) {
    if (ids.isEmpty) return;
    final restore = context.read<AudioPlayerService>().removeUpcomingOccurrences(ids);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _selection = null);
    if (restore == null) {
      _showNotice(null, arabic
          ? 'تغيّرت القائمة. لم تتم الإزالة.'
          : 'Queue changed. Nothing was removed.');
      return;
    }
    _showNotice(restore, arabic
        ? 'عدد الأغاني التي أُزيلت: ${ids.length}'
        : 'Removed ${ids.length} ${ids.length == 1 ? 'song' : 'songs'}');
  }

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
    _showNotice(restore, arabic ? 'تمت إزالة $title' : 'Removed $title');
  }

  void _showNotice(bool Function()? restore, String message) {
    _timeout?.cancel();
    setState(() {
      _restore = restore;
      _notice = message;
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
    final layout = context.select<SettingsService, String>((s) => s.queueLayout);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final queue = queueState.queue;
    var known = 0;
    var seconds = 0;
    for (final track in queue) {
      final value = track.duration ?? 0;
      if (value <= 0) continue;
      known++;
      seconds += value;
    }
    final clock = '${seconds ~/ 3600}:${((seconds ~/ 60) % 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final s = AppStrings.of(context);

    final current = queueState.currentIndex;
    final canSelect = current >= 0 && current + 1 < queue.length &&
        queueState.queueIds.length == queue.length;
    final selecting = _selection != null;
    final upcoming = selecting && canSelect
        ? queueState.queueIds.skip(current + 1).toSet()
        : const <int>{};
    final selected = _selection?.intersection(upcoming) ?? const <int>{};
    final allSelected = upcoming.isNotEmpty && selected.length == upcoming.length;
    final sample = queue.isEmpty
        ? null
        : queue[current >= 0 && current < queue.length ? current : 0];
    final saved = IconButton(
      icon: const Icon(Icons.history_rounded),
      tooltip: arabic ? 'الطوابير المحفوظة' : 'Saved queues',
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SavedQueues())),
    );
    final picker = TextButton.icon(
        icon: const Icon(Icons.view_agenda_outlined),
        label: Text(_layoutLabel(layout, arabic)),
        onPressed: () async {
          final id = await showModalBottomSheet<String>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (sheet) => SafeArea(
              top: false,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  Text(
                    arabic ? 'شكل القائمة لهذا الثيم' : 'Queue layout for this theme',
                    style: Theme.of(sheet).textTheme.titleLarge,
                  ),
                  for (final id in ['classic', 'floating', 'compact', 'artwork'])
                    Semantics(
                      button: true,
                      selected: layout == id,
                      label: _layoutLabel(id, arabic),
                      child: InkWell(
                        onTap: () => Navigator.pop(sheet, id),
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(children: [
                                Row(children: [
                                  Icon(layout == id
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(_layoutLabel(id, arabic))),
                                ]),
                                const SizedBox(height: 8),
                                _QueueTile(
                                  layout: id,
                                  style: uiStyle,
                                  large: large,
                                  title: sample?.title ?? (arabic ? 'عنوان الأغنية' : 'Song title'),
                                  artist: sample?.artist ?? (arabic ? 'الفنان' : 'Artist'),
                                  image: sample?.displayImage ?? '',
                                  playing: true,
                                  onPlay: () {},
                                  onRemove: () {},
                                ),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
          if (!context.mounted || id == null || id == layout) return;
          final settings = context.read<SettingsService>();
          if (settings.uiStyle == uiStyle) {
            settings.setQueueLayout(id);
          }
        },
    );

    if (queue.isEmpty) {
      return ListView(padding: padding, children: [
        if (selecting)
          TextButton(
            onPressed: () => setState(() => _selection = null),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        Wrap(children: [picker, saved]),
        Center(
        child: Text(
          s.queueIsEmpty,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: large ? 18 : null,
          ),
        ),
        ),
      ]);
    }

    final autoplayStart = queueState.autoplayStart;
    final rows = SilkyScroll(
      builder: (context, controller, physics, _) => ReorderableListView.builder(
        scrollController: controller,
        physics: physics,
        buildDefaultDragHandles: false,
        padding: padding,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) header,
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                child: Text(
                  [
                    arabic ? 'عدد المقاطع: ${queue.length}' : '${queue.length} tracks',
                    if (known > 0) '\u2066$clock\u2069',
                    if (known != queue.length)
                      arabic ? 'مدد غير معروفة: ${queue.length - known}'
                          : '${queue.length - known} unknown durations',
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (!selecting)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: arabic ? 'حفظ الطابور كقائمة تشغيل' : 'Save queue as playlist',
                    icon: const Icon(Icons.playlist_add_rounded),
                    onPressed: () => _savePlaylist(List<Track>.of(queue), arabic),
                  ),
                  if (canSelect && (autoplayStart ?? queue.length) - current > 2)
                    IconButton(
                      tooltip: arabic ? 'عكس ترتيب الأغاني التالية دون المقترحات'
                          : 'Reverse upcoming songs, excluding autoplay',
                      icon: const Icon(Icons.swap_vert_rounded),
                      onPressed: () {
                        final undo = player.reverseUpcoming();
                        _showNotice(undo, undo == null
                            ? (arabic ? 'تعذّر تغيير الترتيب الآن' : 'Cannot reorder right now')
                            : (arabic ? 'تم عكس ترتيب الأغاني التالية' : 'Upcoming songs reversed'));
                      },
                    ),
                  if (canSelect)
                    TextButton.icon(
                      icon: const Icon(Icons.checklist_rounded),
                      label: Text(arabic ? 'تحديد التالي' : 'Select upcoming'),
                      onPressed: () {
                        _dismissNotice();
                        setState(() => _selection = <int>{});
                      },
                    ),
                  saved,
                  picker,
                ],
              ),
          ],
        ),
        itemCount: queue.length,
        onReorder: (from, to) {
          if (_selection != null) return;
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
          final gap = switch (layout) {
            'compact' => 2.0,
            'floating' => 14.0,
            _ => large ? 12.0 : 8.0,
          };

          final tile = _QueueTile(
            layout: layout,
            style: uiStyle,
            large: large,
            title: track.title,
            artist: track.artist,
            image: track.displayImage,
            playing: isPlaying,
            index: index,
            count: queue.length,
            onMove: !knownOccurrence || queue.length < 2 ? null : (target) {
              // A sheet can outlive autoplay, reorder, or queue replacement.
              // Resolve the original occurrence only while the order is intact.
              if (!mounted || _selection != null) return;
              final ids = player.queueIds;
              if (ids.length != queueState.queueIds.length ||
                  target < 0 || target >= ids.length || target == index) return;
              for (var i = 0; i < ids.length; i++) {
                if (ids[i] != queueState.queueIds[i]) return;
              }
              if (ids[index] != entryId) return;
              _dismissNotice();
              player.reorderQueue(index, target);
            },
            selecting: selecting,
            selected: selected.contains(entryId),
            onToggle: upcoming.contains(entryId) ? () => _toggle(entryId) : null,
            onPlay: () => player.playFromQueue(index),
            onRemove: !knownOccurrence ? null : () {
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
          );

          // The playing song can't be swiped away: removing it would skip it.
          final row = selecting || isPlaying || !knownOccurrence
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
    return Column(children: [
      if (selecting)
        Material(
          color: scheme.surfaceContainerHigh,
          child: Row(children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).cancelButtonLabel,
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _selection = null),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(arabic
                    ? 'المحدد: ${selected.length}'
                    : '${selected.length} selected'),
              ),
            ),
            IconButton(
              tooltip: allSelected
                  ? (arabic ? 'إلغاء تحديد الكل' : 'Deselect all')
                  : (arabic ? 'تحديد جميع الأغاني التالية' : 'Select all upcoming'),
              icon: Icon(allSelected ? Icons.deselect : Icons.select_all),
              onPressed: upcoming.isEmpty ? null : () => setState(() {
                _selection = allSelected ? <int>{} : Set<int>.of(upcoming);
              }),
            ),
            IconButton(
              tooltip: s.removeFromQueue,
              color: scheme.error,
              icon: const Icon(Icons.delete_outline),
              onPressed: selected.isEmpty ? null : () => _removeSelected(selected),
            ),
          ]),
        ),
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

String _layoutLabel(String id, bool ar) => switch (id) {
  'floating' => ar ? 'بطاقات عائمة' : 'Floating',
  'compact' => ar ? 'مدمجة' : 'Compact',
  'artwork' => ar ? 'أغلفة كبيرة' : 'Artwork',
  _ => ar ? 'كلاسيكية' : 'Classic',
};

/// Both the live queue and its picker use this exact row. Preview rows omit
/// the drag listener because they are outside the reorderable list.
class _QueueTile extends StatelessWidget {
  const _QueueTile({
    required this.layout,
    required this.style,
    required this.large,
    required this.title,
    required this.artist,
    required this.image,
    required this.playing,
    required this.onPlay,
    required this.onRemove,
    this.index,
    this.count = 0,
    this.onMove,
    this.selecting = false,
    this.selected = false,
    this.onToggle,
  });

  final String layout;
  final AppUiStyle style;
  final bool large;
  final String title;
  final String artist;
  final String image;
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback? onRemove;
  final int? index;
  final int count;
  final ValueChanged<int>? onMove;
  final bool selecting;
  final bool selected;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final monolith = style == AppUiStyle.monolith;
    final liquid = style == AppUiStyle.liquid;
    final floating = layout == 'floating';
    final compact = layout == 'compact';
    final artwork = layout == 'artwork';
    final radius = monolith ? 0.0 : floating ? 28.0 : large || liquid ? 16.0 : 12.0;
    final border = BorderRadius.circular(radius);
    final base = monolith
        ? MonolithTheme.cardBackground(dark)
        : floating || artwork
            ? colors.surfaceContainerHigh
            : large
                ? colors.onSurface.withValues(alpha: .08)
                : Colors.transparent;
    final background = liquid
        ? colors.onSurface.withValues(alpha: playing ? .055 : 0)
        : playing
            ? Color.alphaBlend(colors.primary.withValues(alpha: .14), base)
            : base;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final position = index ?? 0;
    final grip = Icon(Icons.drag_handle, color: colors.onSurfaceVariant);
    final handle = SizedBox.square(
      dimension: 48,
      child: onMove == null ? grip : PopupMenuButton<int>(
        tooltip: ar ? 'نقل $title، ${position + 1} من $count'
            : 'Move $title, ${position + 1} of $count',
        icon: grip,
        onSelected: onMove,
        itemBuilder: (_) => [
          if (position > 1)
            PopupMenuItem(value: 0, child: Text(ar ? 'إلى البداية' : 'Move to top')),
          if (position > 0)
            PopupMenuItem(value: position - 1, child: Text(ar ? 'لأعلى' : 'Move up')),
          if (position + 1 < count)
            PopupMenuItem(value: position + 1, child: Text(ar ? 'لأسفل' : 'Move down')),
          if (position + 2 < count)
            PopupMenuItem(value: count - 1, child: Text(ar ? 'إلى النهاية' : 'Move to bottom')),
        ],
      ),
    );

    Widget tile = Material(
      color: background,
      elevation: floating && !liquid ? 3 : 0,
      shadowColor: colors.shadow.withValues(alpha: .25),
      shape: RoundedRectangleBorder(
        borderRadius: border,
        side: monolith
            ? BorderSide(color: playing
                ? colors.primary.withValues(alpha: .55)
                : MonolithTheme.border(dark))
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selecting ? onToggle : onPlay,
        child: LayoutBuilder(builder: (context, constraints) {
          final narrow = constraints.maxWidth < 340;
          final showArt = !compact && constraints.maxWidth >= 200;
          final size = artwork
              ? narrow ? 68.0 : large ? 112.0 : 92.0
              : narrow ? 40.0 : large ? 60.0 : 50.0;
          final fallback = ColoredBox(
            color: colors.surfaceContainerHighest,
            child: Icon(Icons.music_note, color: colors.onSurfaceVariant),
          );
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 0 : large ? 12 : 4,
              vertical: compact ? 0 : large ? 10 : 7,
            ),
            child: Row(children: [
              if (selecting)
                Checkbox(
                  value: selected,
                  semanticLabel: title,
                  onChanged: onToggle == null ? null : (_) => onToggle!(),
                )
              else if (index != null)
                ReorderableDragStartListener(index: index!, child: handle)
              else
                handle,
              if (showArt) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(monolith ? 0 : floating ? size / 2 : 8),
                  child: SizedBox.square(
                    dimension: size,
                    child: image.isEmpty
                        ? fallback
                        : AppArtworkImage(
                            imageUrl: image,
                            fit: BoxFit.cover,
                            memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                            placeholder: (_, __) => fallback,
                            errorWidget: (_, __, ___) => fallback,
                          ),
                  ),
                ),
                SizedBox(width: narrow ? 8 : 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (artwork && playing)
                      Icon(Icons.graphic_eq_rounded, size: 20, color: colors.onSurface),
                    Text(
                      compact ? '$title · $artist' : title,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: playing ? FontWeight.bold : FontWeight.w500,
                        fontSize: artwork ? 17 : large ? 16 : null,
                      ),
                      maxLines: artwork ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!compact)
                      Text(
                        artist,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (liquid && playing && !artwork)
                Icon(Icons.graphic_eq_rounded, color: colors.onSurface, size: 18),
              if (!selecting)
                IconButton(
                  icon: Icon(liquid ? Icons.remove_circle_outline_rounded : Icons.remove_circle_outline),
                  color: liquid ? colors.onSurfaceVariant : colors.error,
                  tooltip: s.removeFromQueue,
                  onPressed: onRemove,
                ),
              if (!selecting && large && !narrow)
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  color: colors.primary,
                  tooltip: s.playLabel,
                  onPressed: onPlay,
                ),
            ]),
          );
        }),
      ),
    );
    if (liquid) {
      tile = LiquidGlassTheme.glassSurface(radius: radius, child: tile);
    }
    return floating
        ? Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: tile)
        : tile;
  }
}
