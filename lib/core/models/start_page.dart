/// Indices follow AppShell's screen list, independently of tab display order.
enum StartPage {
  home('home', 0),
  library('library', 1),
  search('search', 3),
  settings('settings', 2);

  const StartPage(this.id, this.screen);
  final String id;
  final int screen;

  static StartPage read(Object? id) => values.firstWhere(
      (page) => page.id == id, orElse: () => home);

  int resolve(Iterable<int> visible) {
    if (visible.contains(screen)) return screen;
    if (visible.contains(home.screen)) return home.screen;
    return visible.isEmpty ? home.screen : visible.first;
  }
}
