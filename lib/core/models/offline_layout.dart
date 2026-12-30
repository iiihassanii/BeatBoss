enum OfflineLayout {
  groupsFirst('groups_first', 'Collections first', 'المجموعات أولاً'),
  songsFirst('songs_first', 'Songs first', 'الأغاني أولاً'),
  groupsOnly('groups_only', 'Collections only', 'المجموعات فقط'),
  songsOnly('songs_only', 'Songs only', 'الأغاني فقط'),
  hidden('hidden', 'Hide both', 'إخفاء القسمين');

  const OfflineLayout(this.id, this.label, this.arabic);
  final String id, label, arabic;

  static OfflineLayout read(Object? raw) => values.firstWhere(
    (v) => v.id == raw, orElse: () => groupsFirst);
}
