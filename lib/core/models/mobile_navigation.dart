import 'start_page.dart';

enum DockStyle {
  theme('theme', 'Theme default', 'افتراضي الثيم'),
  classic('classic', 'Classic', 'كلاسيكي'),
  pill('pill', 'Floating pill', 'عائم'),
  glass('glass', 'Liquid Glass', 'زجاجي'),
  minimal('minimal', 'Minimal', 'بسيط'),
  icons('icons', 'Icon only', 'أيقونات'),
  monolith('monolith', 'Monolith', 'مونوليث');

  const DockStyle(this.id, this.label, this.ar);
  final String id, label, ar;
}

class MobileNavigation {
  const MobileNavigation({
    this.style = DockStyle.theme,
    this.tabs = StartPage.values,
    this.iconSize = 24,
    this.labelSize = 11,
  });

  final DockStyle style;
  final List<StartPage> tabs;
  final int iconSize, labelSize;
  Iterable<int> get screens => tabs.map((page) => page.screen);

  String get encoded => [
        style.id,
        iconSize,
        labelSize,
        ...tabs.map((item) => item.id),
      ].join('|');

  static MobileNavigation parse(Object? raw) {
    if (raw is! String) return const MobileNavigation();
    final parts = raw.split('|');
    if (parts.length < 4) return const MobileNavigation();
    final style = DockStyle.values.firstWhere((item) => item.id == parts.first,
        orElse: () => DockStyle.theme);
    if (style == DockStyle.theme) return const MobileNavigation();
    final visible = <StartPage>{};
    for (final id in parts.skip(3)) {
      for (final item in StartPage.values) {
        if (item.id == id) visible.add(item);
      }
    }
    visible.addAll([StartPage.home, StartPage.settings]);
    return MobileNavigation(
      style: style,
      tabs: List.unmodifiable(visible),
      iconSize: (int.tryParse(parts[1]) ?? 24).clamp(20, 30).toInt(),
      labelSize: (int.tryParse(parts[2]) ?? 11).clamp(10, 14).toInt(),
    );
  }
}
