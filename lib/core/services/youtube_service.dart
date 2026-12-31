import 'package:darttubefix/darttubefix.dart';

import '../models/models.dart';
import '../utils/playlist_link.dart';
import 'ytmusic_innertube.dart';

/// YouTube / YouTube Music playlist metadata service powered by
/// `YtMusicInnerTube` (`WEB_REMIX`) and `darttubefix` (no `youtube_explode_dart`).
class YouTubeService {
  final YtMusicInnerTube _ytm;

  YouTubeService({YtMusicInnerTube? innerTube})
      : _ytm = innerTube ?? YtMusicInnerTube();

  String? extractPlaylistId(String url) => PlaylistLink.youtubeId(url);

  bool isValidPlaylistUrl(String url) => extractPlaylistId(url) != null;

  /// Get playlist tracks (metadata only - title, channel) using YouTube Music
  /// InnerTube (`WEB_REMIX`) with `darttubefix` WEB fallback.
  Future<List<YouTubePlaylistItem>> getPlaylistTracks(String url) async {
    try {
      final playlistId = extractPlaylistId(url);
      if (playlistId == null) {
        print('[YouTube] Invalid playlist URL');
        return const [];
      }

      print('[YouTube] Fetching playlist via YT Music InnerTube: $playlistId');
      final results = await _ytm
          .getPlaylistItems(playlistId)
          .timeout(const Duration(seconds: 20));
      print('[YouTube] Found ${results.length} tracks');
      return results;
    } catch (e) {
      throw const FormatException(
          'Could not load this playlist. Check that it is public and try again.');
    }
  }

  /// Fetch single video/song info via `darttubefix`.
  Future<YouTubePlaylistItem?> getVideoInfo(String videoId) async {
    try {
      final yt = YouTube(
        'https://music.youtube.com/watch?v=$videoId',
        client: 'WEB_MUSIC',
      );
      final title = await yt.title;
      final author = await yt.author;
      return YouTubePlaylistItem(
        videoId: videoId,
        title: title,
        channel: author,
      );
    } catch (e) {
      print('[YouTube] Error getting video info: $e');
      return null;
    }
  }

  void dispose() {}
}
