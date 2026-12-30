import '../../core/models/models.dart';

/// Local comparison only. Provider queries and the original metadata are intact.
class LocalMatch {
  static final _marks = RegExp(r'[\u0300-\u036f\u0640\u064b-\u065f\u0670\u06d6-\u06ed]');
  static final _alef = RegExp('[أإآٱ]');
  static final _ya = RegExp('[ىی]');
  static final _spaces = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static String normalize(String text) => text.toLowerCase()
      .replaceAll(_marks, '')
      .replaceAll(_alef, 'ا')
      .replaceAll(_ya, 'ي')
      .replaceAll('ک', 'ك')
      .replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}')
      .replaceAll(_spaces, ' ').trim();

  // One insertion, deletion, substitution or adjacent transposition. Short
  // queries stay literal so artist initials never match arbitrary words.
  static bool _near(String a, String b) {
    if (a.length < 4 || b.length < 3 || (a.length - b.length).abs() > 1) {
      return false;
    }
    if (a.length > b.length) {
      final tmp = a;
      a = b;
      b = tmp;
    }
    var i = 0;
    while (i < a.length && a[i] == b[i]) { i++; }
    if (i == a.length) return true;
    if (a.length != b.length) return a.substring(i) == b.substring(i + 1);
    if (a.substring(i + 1) == b.substring(i + 1)) return true;
    return i + 1 < a.length && a[i] == b[i + 1] && a[i + 1] == b[i] &&
        a.substring(i + 2) == b.substring(i + 2);
  }

  static List<Track> rank(String raw, Iterable<Track> source) {
    final query = normalize(raw);
    if (query.isEmpty) return const [];
    final terms = query.split(' ').toSet();
    final buckets = List.generate(5, (_) => <Track>[]);
    for (final track in source) {
      final title = normalize(track.title);
      final artist = normalize(track.artist);
      final text = '$title $artist ${normalize(track.albumTitle ?? '')}';
      if (title == query || artist == query) {
        buckets[0].add(track);
      } else if (title.startsWith(query)) {
        buckets[1].add(track);
      } else if (title.contains(query) || artist.contains(query)) {
        buckets[2].add(track);
      } else {
        final missing = terms.where((t) => !text.contains(t)).toList();
        if (missing.isEmpty) {
          buckets[3].add(track);
        } else if (missing.length == 1 && missing.single.length >= 4 &&
            text.split(' ').any((word) => _near(missing.single, word))) {
          buckets[4].add(track);
        }
      }
    }
    return merge(buckets.expand((b) => b));
  }

  /// Deduplicate only known identities. Do not collapse covers, live cuts
  /// or different providers merely because their display titles match.
  static List<Track> merge(Iterable<Track> tracks) {
    final seen = <(String, String)>{};
    final output = <Track>[];
    for (final track in tracks) {
      final provider = track.addonId ?? '';
      final remote = track.addonTrackId;
      final id = provider.isNotEmpty && remote != null && remote.isNotEmpty
          ? remote : track.id;
      if (id.isEmpty || seen.add((provider, id))) output.add(track);
    }
    return output;
  }
}
