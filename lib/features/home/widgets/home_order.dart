import 'package:flutter/material.dart';
import '../../../core/models/home_layout.dart';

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

  final List<HomeBlock> items;
  final Set<HomeBlock> hidden;

  String get encoded => items.map((item) =>
      hidden.contains(item) ? '-${item.id}' : item.id).join(',');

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
    return HomeOrder(ordered.toList(), hidden);
  }

  // Skip absent data without discarding its saved position.
  List<Widget> render(Map<HomeBlock, Widget> sections) => [
    for (final item in items)
      if (!hidden.contains(item) && sections.containsKey(item))
        KeyedSubtree(key: ValueKey('home-block-${item.id}'), child: sections[item]!),
  ];
}
