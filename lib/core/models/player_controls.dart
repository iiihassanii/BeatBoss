enum ExtraControl {
  lyrics('lyrics', 'Lyrics'),
  queue('queue', 'Queue'),
  timer('timer', 'Sleep timer'),
  stats('stats', 'Audio info');

  const ExtraControl(this.id, this.label);
  final String id, label;

  static const defaults = [lyrics, queue];

  static List<ExtraControl> read(Object? raw) {
    if (raw is! String) return defaults;
    if (raw.isEmpty) return const [];
    final selected = <ExtraControl>{};
    for (final id in raw.split(',')) {
      for (final option in values) {
        if (id == option.id) selected.add(option);
      }
    }
    return selected.isEmpty ? defaults : List.unmodifiable(selected);
  }
}

enum TrackSwipe {
  standard('standard', 'Normal'),
  reverse('reverse', 'Reverse'),
  off('off', 'Off');

  const TrackSwipe(this.id, this.label);
  final String id, label;

  static TrackSwipe read(Object? raw) => switch (raw) {
    'reverse' => reverse,
    'off' => off,
    _ => standard,
  };
}

enum TransportOrder {
  standard('standard', 'Shuffle first', 'العشوائي أولاً'),
  repeatFirst('repeat_first', 'Repeat first', 'التكرار أولاً'),
  essential('essential', 'Essential', 'الأساسية');

  const TransportOrder(this.id, this.label, this.arabic);
  final String id, label, arabic;

  static TransportOrder read(Object? raw) => values.firstWhere(
      (item) => item.id == raw, orElse: () => standard);
}

enum CoverLyrics {
  hidden('hidden', 'Hidden', 'مخفي'),
  single('single', 'Current line', 'السطر الحالي'),
  inline('inline', 'Three lines', 'ثلاثة أسطر'),
  full('full', 'Full lyrics', 'كل الكلمات');

  const CoverLyrics(this.id, this.label, this.arabic);
  final String id, label, arabic;

  static CoverLyrics read(Object? raw) => values.firstWhere(
      (item) => item.id == raw, orElse: () => hidden);
}
