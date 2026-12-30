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
