import 'models.dart';

/// A saved playlist's original identity, label and ordered track IDs. Audio
/// files stay in the shared download registry, never duplicated per playlist.
class DownloadedPlaylist {
  const DownloadedPlaylist({
    required this.id,
    required this.name,
    this.trackIds = const [],
  });

  final String id;
  final String name;
  final List<String> trackIds;

  factory DownloadedPlaylist.fromJson(Map<String, dynamic> json) =>
      DownloadedPlaylist(
        id: json['id'] as String,
        name: json['name'] as String,
        trackIds: (json['trackIds'] as List).whereType<String>().toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'trackIds': trackIds,
      };
}

/// Read-only view of verified local files. Preserve snapshot order, including
/// tracks shared by several collections, without duplicating files.
class OfflineShelf {
  OfflineShelf(List<Track> available, Iterable<DownloadedPlaylist> snapshots,
      {Set<String> individual = const {}})
      : _byId = {for (final track in available) track.id: track} {
    final members = <String>{};
    for (final group in snapshots) {
      if (!group.trackIds.any(_byId.containsKey)) continue;
      groups.add(group);
      members.addAll(group.trackIds);
    }
    singles = [
      for (final track in available)
        if (individual.contains(track.id) || !members.contains(track.id)) track,
    ];
  }

  final Map<String, Track> _byId;
  final groups = <DownloadedPlaylist>[];
  late final List<Track> singles;

  List<Track> orderedTracks(DownloadedPlaylist group) => [
        for (final id in group.trackIds)
          if (_byId[id] case final track?) track,
      ];
}
