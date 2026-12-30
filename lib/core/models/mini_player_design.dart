enum MiniPlayerDesign {
  classic('classic', 'Classic'),
  floating('floating', 'Floating'),
  glass('glass', 'Liquid Glass'),
  compact('compact', 'Compact'),
  artwork('artwork', 'Artwork');

  const MiniPlayerDesign(this.id, this.label);
  final String id;
  final String label;

  static MiniPlayerDesign? read(Object? raw) {
    for (final design in values) {
      if (design.id == raw) return design;
    }
    return null;
  }
}
