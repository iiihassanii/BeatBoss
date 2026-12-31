/// Stable IDs are independent of the display labels and enum order.
enum CollectionTreatment {
  amoled('amoled', 'AMOLED Black'),
  monochrome('monochrome', 'Monochrome'),
  retroAnalog('retro_analog', 'Retro Analog'),
  softTouch('soft_touch', 'Soft Touch'),
  cyberpunk('cyberpunk', 'Cyberpunk'),
  soft3d('soft_3d', 'Soft 3D');

  const CollectionTreatment(this.id, this.label);
  final String id;
  final String label;

  static CollectionTreatment? read(Object? raw) {
    for (final item in values) {
      if (item.id == raw) return item;
    }
    return null;
  }
}
