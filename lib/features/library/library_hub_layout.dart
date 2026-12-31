import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../shared/media_card.dart';

enum LibraryLayout {
  theme('theme', 'Theme default', 'افتراضي الثيم'),
  grid('grid', 'Classic grid', 'شبكة'),
  compact('compact', 'Compact list', 'قائمة مضغوطة'),
  large('large', 'Large artwork', 'أغلفة كبيرة'),
  minimal('minimal', 'Minimal list', 'قائمة بسيطة');

  const LibraryLayout(this.id, this.label, this.ar);
  final String id, label, ar;
  static LibraryLayout read(String id) => values.firstWhere(
      (v) => v.id == id, orElse: () => theme);
}

class HubEntry {
  const HubEntry(this.id, this.title, this.subtitle, this.icon, [this.art]);
  final String id, title, subtitle;
  final IconData icon;
  final String? art;
}

class HubTiles extends StatelessWidget {
  const HubTiles({super.key, required this.layout, required this.entries,
      required this.open, required this.columns, required this.spacing});
  final LibraryLayout layout;
  final List<HubEntry> entries;
  final ValueChanged<String> open;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final settings = context.watch<SettingsService>();
    final radius = BorderRadius.circular(
        settings.uiStyle == AppUiStyle.monolith ? 0 : settings.cardRadius);
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final grid = layout == LibraryLayout.grid;
    final large = layout == LibraryLayout.large;
    final minimal = layout == LibraryLayout.minimal;
    Widget tile(HubEntry item) {
      final art = item.art;
      final visual = art == null || art.isEmpty
          ? ColoredBox(color: accent.withValues(alpha: .1),
              child: Center(child: Icon(item.icon, color: accent, size: large ? 42 : 26)))
          : CoverArt(imageUrl: art, seed: item.title, iconSize: 24);
      final text = Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: large ? 19 : 16, fontWeight: FontWeight.w700)),
          if (!minimal) Text(item.subtitle, maxLines: 2,
              overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.onSurfaceVariant)),
        ]);
      return Material(
        key: ValueKey('hub-${item.id}'),
        color: minimal ? Colors.transparent : colors.surfaceContainerLow,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: () => open(item.id),
          child: grid || large
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  AspectRatio(aspectRatio: large ? 2 : 1.5, child: visual),
                  Padding(padding: const EdgeInsets.all(12), child: text),
                ])
              : Padding(padding: EdgeInsets.all(minimal ? 4 : 10),
                  child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48),
                    child: Row(children: [
                      if (!minimal) ...[
                        SizedBox.square(dimension: 44,
                          child: ClipRRect(borderRadius: radius, child: visual)),
                        const SizedBox(width: 12),
                      ],
                      Expanded(child: text),
                      const Icon(Icons.chevron_right_rounded),
                    ]))),
        ),
      );
    }
    return LayoutBuilder(builder: (context, constraints) {
      final limit = MediaQuery.textScalerOf(context).scale(16) > 22 ? 190 : 126;
      final count = grid ? (constraints.maxWidth / limit).floor().clamp(1, columns).toInt()
          : large && constraints.maxWidth >= 680 ? 2 : 1;
      final width = (constraints.maxWidth - spacing * (count - 1)) / count;
      return Wrap(spacing: spacing, runSpacing: spacing, children: [
        for (final entry in entries) SizedBox(width: width, child: tile(entry)),
      ]);
    });
  }
}

class LibraryLayoutPicker extends StatefulWidget {
  const LibraryLayoutPicker({super.key});
  @override
  State<LibraryLayoutPicker> createState() => _PickerState();
}

class _PickerState extends State<LibraryLayoutPicker> {
  late final prefs = context.read<SettingsService>();
  late final style = prefs.uiStyle;
  late LibraryLayout layout = LibraryLayout.read(prefs.libraryLayoutId);
  late int columns = prefs.libraryColumns;
  late double spacing = prefs.librarySpacing;
  late List<String> order = [...{...prefs.hubOrder, ...SettingsService.defaultLibrarySectionOrder, 'listening_stats'}];
  late Set<String> hidden = {...prefs.hubHidden};
  bool saving = false;
  String? feedback;

  void move(int index, int by) => setState(() {
    final value = order.removeAt(index);
    order.insert(index + by, value);
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final entries = <HubEntry>[
      HubEntry('favourites', s.likedSongs, '24', Icons.favorite_rounded),
      HubEntry('playlists', s.playlists, '6', Icons.queue_music_rounded),
      HubEntry('albums', s.albums, '12', Icons.album_rounded),
      HubEntry('downloads', s.downloads, '38', Icons.download_done_rounded),
      HubEntry('local_folders', s.localFolders, '2', Icons.folder_rounded),
      HubEntry('cloud', s.cloud, '1', Icons.cloud_rounded),
      HubEntry('cache', s.cache, '10', Icons.cached_rounded),
      HubEntry('listening_stats', ar ? 'إحصائيات الاستماع' : 'Listening stats', '7d', Icons.bar_chart),
    ];
    final byId = {for (final item in entries) item.id: item};
    final visible = [for (final id in order)
      if (!hidden.contains(id) && byId.containsKey(id)) byId[id]!];
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'تخطيط المكتبة' : 'Library layout')),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, children: [
            for (final item in LibraryLayout.values)
              ChoiceChip(label: Text(ar ? item.ar : item.label),
                selected: item == layout, onSelected: (_) => setState(() {
                  layout = item;
                  feedback = null;
                })),
          ]),
          if (layout == LibraryLayout.theme)
            Text(ar ? 'يستخدم شكل المكتبة الأصلي للثيم.' : 'Uses the original library for this theme.')
          else ...[
            if (layout == LibraryLayout.grid) ...[
              Text('${ar ? "الأعمدة" : "Columns"} · $columns'),
              Slider(value: columns.toDouble(), min: 2, max: 4, divisions: 2,
                onChanged: (v) => setState(() => columns = v.round())),
            ],
            Text('${ar ? "المسافات" : "Spacing"} · ${spacing.round()}'),
            Slider(value: spacing, min: 4, max: 20, divisions: 4,
              onChanged: (v) => setState(() => spacing = v)),
            Text(feedback ?? (ar ? 'معاينة بأرقام تجريبية' : 'Preview with sample counts')),
            const SizedBox(height: 10),
            HubTiles(layout: layout, entries: visible.take(4).toList(),
                columns: columns, spacing: spacing,
                open: (id) => setState(() => feedback = byId[id]!.title)),
            const SizedBox(height: 18),
            Text(ar ? 'الأقسام المتاحة فقط تظهر في المكتبة.' :
                'Only available sections appear in your library.'),
            for (var i = 0; i < order.length; i++)
              if (byId.containsKey(order[i]))
                Row(children: [
                  Checkbox(value: !hidden.contains(order[i]),
                    semanticLabel: byId[order[i]]!.title,
                    onChanged: (value) => setState(() {
                      if (value == true) {
                        hidden.remove(order[i]);
                      } else if (visible.length > 1) {
                        hidden.add(order[i]);
                      }
                    })),
                  Expanded(child: Text(byId[order[i]]!.title)),
                  IconButton(tooltip: ar ? 'أعلى' : 'Move up',
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: i == 0 ? null : () => move(i, -1)),
                  IconButton(tooltip: ar ? 'أسفل' : 'Move down',
                    icon: const Icon(Icons.arrow_downward),
                    onPressed: i == order.length - 1 ? null : () => move(i, 1)),
                ]),
          ],
        ])),
        Padding(padding: const EdgeInsets.all(16), child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: saving ? null : () => setState(() {
              layout = LibraryLayout.theme;
              order = [...SettingsService.defaultLibrarySectionOrder, 'listening_stats'];
              hidden.clear();
              columns = 2;
              spacing = 12;
              feedback = null;
            }), child: Text(ar ? 'إعادة ضبط' : 'Reset')),
            FilledButton(onPressed: saving ? null : () async {
              if (prefs.uiStyle != style) return;
              setState(() => saving = true);
              try {
                await prefs.setLibraryLayout(layout.id, columns, spacing, order, hidden);
                if (context.mounted) Navigator.maybePop(context);
              } finally {
                if (mounted) setState(() => saving = false);
              }
            }, child: Text(ar ? 'تطبيق' : 'Apply')),
          ])),
      ])),
    );
  }
}
