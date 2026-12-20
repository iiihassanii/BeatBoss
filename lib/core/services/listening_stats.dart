import '../models/models.dart';

typedef PlayCount = ({
  String name,
  String? subtitle,
  String? artwork,
  int count
});

typedef ListeningSummary = ({
  int plays,
  int tracks,
  int artists,
  List<PlayCount> topTracks,
  List<PlayCount> topArtists,
});

/// Stores play metadata and artwork references only, never a media stream or
/// full provider payload. Artwork with credentials or query tokens is omitted.
class ListeningPlay {
  const ListeningPlay(this.title, this.artist, this.at,
      {this.cover, this.artistPhoto});

  final String title;
  final String artist;
  final DateTime at;
  final String? cover;
  final String? artistPhoto;

  Map<String, dynamic> toJson() => {
        'title': title,
        'artist': artist,
        'at': at.toUtc().toIso8601String(),
        if (cover != null) 'cover': cover,
        if (artistPhoto != null) 'artistPhoto': artistPhoto,
      };

  static ListeningPlay? tryParse(dynamic value) {
    if (value is! Map ||
        value['title'] is! String ||
        value['artist'] is! String ||
        value['at'] is! String) return null;
    final at = DateTime.tryParse(value['at'] as String);
    return at == null
        ? null
        : ListeningPlay(value['title'] as String, value['artist'] as String, at,
            cover: _artRef(value['cover']),
            artistPhoto: _artRef(value['artistPhoto']));
  }
}

/// Qualify a play after ten seconds of forward playback, excluding jumps.
/// The caller resets this at each real track transition, not metadata refresh.
class ListeningPlayCounter {
  static const qualifyingTime = Duration(seconds: 10);
  static const _maxTick = Duration(seconds: 2);
  Duration? _previous;
  Duration _listened = Duration.zero;
  bool _recorded = false;

  void reset() {
    _previous = null;
    _listened = Duration.zero;
    _recorded = false;
  }

  void breakProgress() => _previous = null;

  bool sample(Duration position, {required bool playing}) {
    if (!playing) {
      breakProgress();
      return false;
    }
    final previous = _previous;
    _previous = position;
    if (previous == null) return false;
    final delta = position - previous;
    if (delta < const Duration(seconds: -2) && position < _maxTick) {
      reset();
      _previous = position;
    }
    if (_recorded || delta <= Duration.zero || delta > _maxTick) return false;
    _listened += delta;
    if (_listened < qualifyingTime) return false;
    return _recorded = true;
  }
}

ListeningSummary summarizeListening(
  Iterable<ListeningPlay> events, {
  required DateTime now,
  required int days,
}) {
  final cutoff = now.subtract(Duration(days: days));
  final tracks = <String, PlayCount>{};
  final artists = <String, PlayCount>{};
  var total = 0;
  for (final e in events) {
    if (e.at.isBefore(cutoff) || e.at.isAfter(now)) continue;
    total++;
    final title = e.title.trim();
    final artist = e.artist.trim();
    final artistKey = artist.toLowerCase();
    final trackKey = '${title.toLowerCase()}\u0000$artistKey';
    final track = tracks[trackKey];
    tracks[trackKey] = (
      name: title,
      subtitle: artist,
      artwork: e.cover ?? track?.artwork,
      count: (track?.count ?? 0) + 1
    );
    if (artistKey.isNotEmpty) {
      final act = artists[artistKey];
      artists[artistKey] = (
        name: artist,
        subtitle: null,
        artwork: e.artistPhoto ?? act?.artwork,
        count: (act?.count ?? 0) + 1
      );
    }
  }
  List<PlayCount> top(Map<String, PlayCount> values) => (values.values.toList()
        ..sort((a, b) {
          final count = b.count.compareTo(a.count);
          return count == 0 ? a.name.compareTo(b.name) : count;
        }))
      .take(5)
      .toList(growable: false);

  return (
    plays: total,
    tracks: tracks.length,
    artists: artists.length,
    topTracks: top(tracks),
    topArtists: top(artists)
  );
}

String? _artRef(Object? value) {
  if (value is! String || value.isEmpty || value.length > 1800) return null;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty)
    return null;
  if ((uri.scheme == 'https' || uri.scheme == 'http') && uri.hasAuthority)
    return value;
  if (!uri.hasScheme &&
      (value.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(value)))
    return value;
  if (uri.isScheme('file')) {
    try {
      return uri.toFilePath();
    } catch (_) {
      return null;
    }
  }
  return null;
}

ListeningPlay playFromTrack(Track track, DateTime at, {String? artistPhoto}) =>
    ListeningPlay(
      track.title,
      track.artist,
      at,
      cover: _artRef(track.albumCover),
      artistPhoto: _artRef(artistPhoto ??
          track.rawData?['artistArtworkURL'] ??
          track.rawData?['artistImage']),
    );
