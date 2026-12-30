enum HomeLayout {
  theme('theme', 'Theme default', 'افتراضي الثيم'),
  editorial('editorial', 'Editorial', 'مجلة'),
  compact('compact', 'Compact', 'مضغوط'),
  bento('bento', 'Bento', 'شبكة'),
  minimal('minimal', 'Minimal', 'بسيط'),
  immersive('immersive', 'Immersive', 'غامر'),
  dashboard('dashboard', 'Dashboard', 'لوحة المعلومات');

  const HomeLayout(this.id, this.label, this.arabic);
  final String id, label, arabic;
  static HomeLayout read(Object? raw) => values.firstWhere(
      (v) => v.id == raw, orElse: () => theme);
}
