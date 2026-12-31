import '../../shared/shelf_presentation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/home_layout.dart';
import '../../../core/services/settings_service.dart';

enum HomeBlock {
  picks('picks', 'Quick picks', 'اختيارات سريعة'),
  playlists('playlists', 'Playlists', 'قوائم التشغيل'),
  downloads('offline', 'Downloads', 'التنزيلات'),
  mixes('mixes', 'Made for you', 'صُنعت لك'),
  related('related', 'Recommendations', 'التوصيات'),
  charts('charts', 'Charts', 'الأكثر رواجاً'),
  recent('recent', 'Recently played', 'التشغيل الأخير'),
  catalog('catalog', 'Add-on catalog', 'محتوى الإضافات'),
  tags('tags', 'Genres & tags', 'الأنواع والوسوم');

  const HomeBlock(this.id, this.label, this.ar);
  final String id, label, ar;
}

class HomeOrder {
  HomeOrder(this.items, this.hidden);

  final modes = <HomeBlock, ShelfMode>{};
  final limits = <HomeBlock, int>{};

  ShelfMode mode(HomeBlock block) => modes[block] ?? ShelfMode.original;
  int limit(HomeBlock block) => limits[block] ?? 0;

  Widget wrap(HomeBlock item, Widget child) => ShelfPresentation(
      mode: mode(item), limit: limit(item), child: child);

  final List<HomeBlock> items;
  final Set<HomeBlock> hidden;

  String get encoded => [
    for (final item in items) hidden.contains(item) ? '-${item.id}' : item.id,
    // Older readers ignore these unknown tokens and retain order/visibility.
    for (final item in items)
      if (mode(item) != ShelfMode.original || limit(item) != 0)
        '@${item.id}:${mode(item).name}:${limit(item)}',
  ].join(',');

  factory HomeOrder.read(HomeLayout layout, String raw) {
    const offline = HomeBlock.downloads;
    const playlists = HomeBlock.playlists;
    final first = layout == HomeLayout.dashboard || layout == HomeLayout.minimal;
    final pinned = layout == HomeLayout.dashboard || layout == HomeLayout.bento;
    final defaults = [
      if (first) offline,
      if (pinned) playlists,
      HomeBlock.picks,
      if (!pinned) playlists,
      if (layout == HomeLayout.compact) offline,
      HomeBlock.mixes,
      HomeBlock.related,
      HomeBlock.charts,
      HomeBlock.recent,
      HomeBlock.catalog,
      HomeBlock.tags,
      if (!first && layout != HomeLayout.compact) offline,
    ];
    final ordered = <HomeBlock>{};
    final hidden = <HomeBlock>{};
    for (final token in raw.split(',')) {
      final disabled = token.startsWith('-');
      final id = disabled ? token.substring(1) : token;
      for (final item in defaults) {
        if (item.id == id && ordered.add(item) && disabled) hidden.add(item);
      }
    }
    ordered.addAll(defaults);
    final order = HomeOrder(ordered.toList(), hidden);
    for (final token in raw.split(',')) {
      if (!token.startsWith('@')) continue;
      final parts = token.substring(1).split(':');
      if (parts.length != 3) continue;
      for (final block in defaults) {
        if (block.id != parts.first || block == HomeBlock.downloads) continue;
        final count = int.tryParse(parts.last);
        if (const [2, 4, 6, 8, 12].contains(count)) order.limits[block] = count!;
        for (final mode in ShelfMode.values) {
          if (mode.name == parts[1]) order.modes[block] = mode;
        }
      }
    }
    return order;
  }

  // Skip absent data without discarding its saved position.
  List<Widget> render(Map<HomeBlock, Widget> sections) => [
    for (final item in items)
      if (!hidden.contains(item) && sections.containsKey(item))
        KeyedSubtree(key: ValueKey('home-block-${item.id}'), child: wrap(item, sections[item]!)),
  ];
}

/// Renders [child] only while the user's Home order keeps [block] visible.
///
/// The shared Home tree already skips hidden blocks by not calling them. A
/// style's own Home composition calls the shared sections directly, so it wraps
/// each one in this slot and inherits the same show/hide choice without a
/// second copy of the rule.
class HomeBlockSlot extends StatelessWidget {
  const HomeBlockSlot({super.key, required this.block, required this.child});

  final HomeBlock block;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout =
        context.select<SettingsService, HomeLayout>((s) => s.homeLayout);
    final raw =
        context.select<SettingsService, String>((s) => s.homeSections);
    final order = HomeOrder.read(layout, raw);
    if (order.hidden.contains(block)) {
      return const SizedBox.shrink();
    }
    // The same shelf mode and item count the shared tree applies, so a style
    // composition shows the layout the user chose rather than the default one.
    return order.wrap(block, child);
  }
}

/// A style's Home sections in the order the user saved.
///
/// A style view keeps its own hero, header and background, and hands its
/// sections here by block. Blocks the user hid stay out, and the saved order
/// decides the sequence, so a style composition honours the same choice the
/// shared Home tree does instead of a hardcoded one.
class HomeOrderedSections extends StatelessWidget {
  const HomeOrderedSections({
    super.key,
    required this.sections,
    this.spacing = 18,
  });

  final Map<HomeBlock, Widget> sections;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final layout =
        context.select<SettingsService, HomeLayout>((s) => s.homeLayout);
    final raw =
        context.select<SettingsService, String>((s) => s.homeSections);
    final rendered = HomeOrder.read(layout, raw).render(sections);
    if (rendered.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rendered.length; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          rendered[i],
        ],
      ],
    );
  }
}
