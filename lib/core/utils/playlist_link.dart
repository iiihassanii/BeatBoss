/// Only documented provider hosts and public playlist paths are accepted.
/// Strip sharing/tracking parameters before sending references to providers.
class PlaylistLink {
  static final _spotifyId = RegExp(r'^[A-Za-z0-9]{22}$');
  static final _youtubeId = RegExp(r'^[A-Za-z0-9_-]{2,120}$');

  static Uri? _url(String raw) {
    final url = Uri.tryParse(raw.trim());
    if (url == null ||
        url.scheme != 'https' ||
        url.userInfo.isNotEmpty ||
        url.port != 443) return null;
    return url;
  }

  static String? youtubeId(String raw) {
    final url = _url(raw);
    if (url == null ||
        !const {
          'youtube.com',
          'www.youtube.com',
          'm.youtube.com',
          'music.youtube.com',
          'youtu.be'
        }.contains(url.host)) return null;
    if (url.host != 'youtu.be' &&
        url.path != '/playlist' &&
        url.path != '/watch') return null;
    final params = url.queryParametersAll['list'];
    if (params == null ||
        params.length != 1 ||
        !_youtubeId.hasMatch(params.single)) return null;
    return params.single;
  }

  static String? spotifyId(String raw) {
    final url = _url(raw);
    if (url == null || url.host != 'open.spotify.com') return null;
    var segments =
        url.pathSegments.where((segment) => segment.isNotEmpty).toList();
    if (segments.isNotEmpty &&
        RegExp(r'^intl-[a-zA-Z-]+$').hasMatch(segments.first)) {
      segments = segments.sublist(1);
    }
    if (segments.length != 2 ||
        segments.first != 'playlist' ||
        !_spotifyId.hasMatch(segments.last)) return null;
    return segments.last;
  }

  static String? workerParameter(String raw) {
    final id = spotifyId(raw);
    if (id != null) return id;
    final url = _url(raw);
    if (url == null) return null;
    final path = url.pathSegments;
    final isTidal = const {'tidal.com', 'www.tidal.com', 'listen.tidal.com'}
            .contains(url.host) &&
        path.contains('playlist');
    final isApple = url.host == 'music.apple.com' && path.contains('playlist');
    if (!isTidal && !isApple) return null;
    final index = path.indexOf('playlist');
    if (index + 1 >= path.length || path[index + 1].isEmpty) return null;
    return Uri(scheme: 'https', host: url.host, pathSegments: path).toString();
  }
}
