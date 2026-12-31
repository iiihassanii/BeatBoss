import '../shared/shelf_presentation.dart';
import '../home/widgets/home_order.dart';
import '../home/widgets/home_playlists.dart';
import '../shared/media_card.dart';
import '../shared/mix_card.dart';
import '../shared/quick_pick_tile.dart';
import '../shared/shelf_section.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/home_layout.dart';
import '../../core/models/models.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/widgets/home_feature.dart';
import 'widgets/settings_kit.dart';

class HomeLayoutPicker extends StatefulWidget {
  const HomeLayoutPicker({super.key});
  @override
  State<HomeLayoutPicker> createState() => _HomeLayoutPickerState();
}

class _HomeLayoutPickerState extends State<HomeLayoutPicker> {
  HomeLayout? draft;
  AppUiStyle? style;
  String? sections;
  bool saving = false;
  String? feedback;
  final sample = [
    Track(id: 'a', title: 'Evening Drive', artist: 'Studio Demo'),
    Track(id: 'b', title: 'First Light', artist: 'Horizon'),
    Track(id: 'c', title: 'After Rain', artist: 'River'),
    Track(id: 'd', title: 'North', artist: 'Studio Demo'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final current = settings.uiStyle;
    final layout = style == current ? draft ?? settings.homeLayout : settings.homeLayout;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final raw = style == current ? sections ?? settings.homeSections : settings.homeSections;
    final order = HomeOrder.read(layout, raw);
    void update() => setState(() {
      style = current;
      draft = layout;
      sections = order.encoded;
    });
    void move(int index, int target) {
      final item = order.items.removeAt(index);
      order.items.insert(target, item);
      update();
    }
    void select(HomeLayout next) => setState(() {
      if (style != current) sections = null;
      style = current;
      draft = next;
      feedback = null;
    });
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'تخطيط الرئيسية' : 'Home layout')),
      body: SafeArea(child: Column(children: [
        if (layout != HomeLayout.theme)
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                      ar ? 'معاينة أعلى الصفحة ببيانات تجريبية' : 'Preview · Sample music and counts',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
                const SizedBox(height: 8),
                Material(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: HomeFeature(
                      layout: layout,
                      tracks: sample,
                      playlists: 6,
                      downloads: 48,
                      openTrack: (i) =>
                          setState(() => feedback = sample[i].title),
                      openDownloads: () => setState(
                          () => feedback = ar ? 'التنزيلات' : 'Downloads'),
                      openTab: (_) => setState(
                          () => feedback = ar ? 'المكتبة' : 'Library'),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          SettingsSectionHeader(ar ? 'التخطيط' : 'Layout'),
          SettingsGroupCard(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final item in HomeLayout.values)
                  ChoiceChip(
                    label: Text(ar ? item.arabic : item.label),
                    selected: item == layout,
                    onSelected: saving ? null : (_) => select(item),
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: 4),
          if (layout == HomeLayout.theme)
            Text(ar ? 'يستعيد ترتيب الصفحة الأصلي للثيم الحالي.'
                : 'Restores the original Home screen for this theme.')
          else ...[
            SettingsSectionHeader(
                ar ? 'الأقسام بعد المقدمة' : 'Sections below the header'),
            Text(ar ? 'اسحب للترتيب. تظهر الأقسام عند توفر محتوى.'
                : 'Drag to reorder. Sections appear when content is available.'),
            Material(
              color: AppTheme.cardBackground(
                  Theme.of(context).brightness == Brightness.dark),
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              primary: false,
              buildDefaultDragHandles: false,
              itemCount: order.items.length,
              onReorder: (from, to) => move(from, to > from ? to - 1 : to),
              itemBuilder: (context, i) {
                final item = order.items[i];
                final name = ar ? item.ar : item.label;
                return Column(key: ValueKey('edit-block-${item.id}'), children: [
                  Row(children: [
                  Checkbox(
                    semanticLabel: name,
                    value: !order.hidden.contains(item),
                    onChanged: saving ? null : (value) {
                      if (value == true) {
                        order.hidden.remove(item);
                      } else {
                        order.hidden.add(item);
                      }
                      update();
                    },
                  ),
                  Expanded(child: Text(name)),
                  IconButton(tooltip: ar ? 'رفع $name' : 'Move $name up',
                    onPressed: saving || i == 0 ? null : () => move(i, i - 1),
                    icon: const Icon(Icons.arrow_upward_rounded)),
                  IconButton(tooltip: ar ? 'خفض $name' : 'Move $name down',
                    onPressed: saving || i == order.items.length - 1 ? null : () => move(i, i + 1),
                    icon: const Icon(Icons.arrow_downward_rounded)),
                  ReorderableDragStartListener(
                    enabled: !saving,
                    index: i,
                    child: const SizedBox.square(dimension: 44, child: Icon(Icons.drag_handle)),
                  ),
                  ]),
                  if (item != HomeBlock.downloads && !order.hidden.contains(item))
                    ExpansionTile(
                      tilePadding: const EdgeInsetsDirectional.only(start: 12, end: 12),
                      title: Text(ar ? 'عرض $name' : '$name layout'),
                      children: [
                        Wrap(spacing: 8, children: [
                          for (final mode in ShelfMode.values)
                            if (item != HomeBlock.picks || mode != ShelfMode.grid)
                              ChoiceChip(
                                selected: order.mode(item) == mode,
                                label: Text(switch (mode) {
                                  ShelfMode.original => item == HomeBlock.picks
                                      ? (ar ? 'شبكة تلقائية' : 'Adaptive grid')
                                      : (ar ? 'شريط أفقي' : 'Carousel'),
                                  ShelfMode.grid => ar ? 'شبكة' : 'Grid',
                                  ShelfMode.list => ar ? 'قائمة' : 'List',
                                }),
                                onSelected: saving ? null : (_) {
                                  order.modes[item] = mode;
                                  update();
                                },
                              ),
                        ]),
                        Text(ar ? 'العدد المبدئي لكل صف محتوى' : 'Initial items per shelf'),
                        Wrap(spacing: 8, children: [
                          for (final n in const [0, 2, 4, 6, 8, 12])
                            ChoiceChip(
                              selected: order.limit(item) == n,
                              label: Text(n == 0 ? (ar ? 'تلقائي' : 'Auto') : '$n'),
                              onSelected: saving ? null : (_) {
                                order.limits[item] = n;
                                update();
                              },
                            ),
                        ]),
                        order.wrap(item, _ShelfSample(item: item, sample: [
                          for (var n = 0; n < (order.limit(item) == 0 ? 4 : order.limit(item)); n++)
                            sample[n % sample.length],
                        ])),
                        const SizedBox(height: 14),
                      ],
                    ),
                ]);
              },
              ),
            ),
            Align(alignment: AlignmentDirectional.centerStart, child: TextButton(
              onPressed: saving ? null : () => setState(() {
                style = current;
                draft = layout;
                sections = '';
              }),
              child: Text(ar ? 'استعادة ترتيب التخطيط' : 'Reset sections'),
            )),
            ExpansionTile(
              title: Text(ar ? 'معاينة ترتيب الأقسام' : 'Preview section order'),
              children: [
                if (order.hidden.length == order.items.length)
                  Text(ar ? 'المقدمة فقط' : 'Header only'),
                ...order.render({
                  for (final item in order.items)
                    item: _ShelfSample(item: item, sample: sample),
                }),
              ],
            ),
            if (feedback != null)
              Semantics(liveRegion: true, child: Text('${ar ? 'معاينة' : 'Preview'} · $feedback')),
          ],
        ])),
        Padding(padding: const EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: saving ? null : () {
              sections = '';
              style = current;
              select(HomeLayout.theme);
            },
                child: Text(ar ? 'إعادة ضبط' : 'Reset')),
            FilledButton(
              onPressed: saving || (layout == settings.homeLayout && raw == settings.homeSections) ? null : () async {
                if (settings.uiStyle != current) return;
                setState(() => saving = true);
                try {
                  await settings.setHomeLayout(layout, sections: raw);
                  if (context.mounted && settings.uiStyle == current) Navigator.maybePop(context);
                } finally {
                  if (mounted) setState(() => saving = false);
                }
              },
              child: Text(ar ? 'تطبيق' : 'Apply'),
            ),
          ])),
      ])),
    );
  }
}

class _ShelfSample extends StatelessWidget {
  const _ShelfSample({required this.item, required this.sample});
  final HomeBlock item;
  final List<Track> sample;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final title = ar ? item.ar : item.label;
    final mix = item == HomeBlock.playlists || item == HomeBlock.mixes;
    if (item == HomeBlock.downloads) {
      final settings = context.watch<SettingsService>();
      return ExcludeFocus(child: IgnorePointer(
          child: HomeOfflineSection(preview: settings.offlineLayout)));
    }
    return Padding(padding: const EdgeInsets.only(top: 18),
      child: item == HomeBlock.picks
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              QuickPickGrid(tiles: [
                for (final song in sample) QuickPickTile(title: song.title),
              ]),
            ])
          : ShelfSection(
              title: title,
              height: (mix ? 215.0 : 205.0) +
                  (MediaQuery.textScalerOf(context).scale(25) - 25).clamp(0.0, 150.0) * 2,
              itemWidth: mix ? MixCard.width : MediaCard.width,
              children: [
                for (final song in sample)
                  if (mix)
                    MixCard(title: song.title, subtitle: song.artist)
                  else
                    MediaCard(title: song.title, subtitle: song.artist),
              ],
            ));
  }
}
