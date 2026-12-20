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
