import 'package:dio/dio.dart';

import '../utils/playlist_link.dart';

/// Spotify Service - Scrapes public playlist data
class SpotifyService {
  final Dio _dio = Dio();

  SpotifyService() {
    _dio.options.headers = {
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
      'Accept-Language': 'en-US,en;q=0.9',
    };
  }

  bool isValidPlaylistUrl(String url) =>
      PlaylistLink.workerParameter(url) != null;

  Future<List<SpotifyPlaylistItem>> getPlaylistTracks(String url) async {
    final List<SpotifyPlaylistItem> results = [];
    final parameter = PlaylistLink.workerParameter(url);
    if (parameter == null) return results;
    try {
      final response = await _dio.get(
        'https://beatboss-spotify.thevolecitor.workers.dev/',
        queryParameters: {'playlist': parameter},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 && response.data is List) {
        for (var item in response.data) {
          if (item is! Map) continue;
          final name = (item['name'] ?? item['title'])?.toString();
          final artist = item['artist']?.toString();
          final album = (item['album'] ?? item['albumTitle'])?.toString();
          final artworkUrl = (item['artworkURL'] ??
                  item['artworkUrl'] ??
                  item['image'] ??
                  item['cover'])
              ?.toString();
          final rawDur = item['duration'] ?? item['durationSeconds'];
          int? durationSec;
          if (rawDur is num) {
            durationSec = rawDur.round();
          } else if (rawDur != null) {
            durationSec = int.tryParse(rawDur.toString());
          } else if (item['durationMs'] is num) {
            durationSec = ((item['durationMs'] as num) / 1000).round();
          }
          final isrc = item['isrc']?.toString().trim();

          if (name != null && artist != null) {
            results.add(SpotifyPlaylistItem(
              title: name,
              artist: artist,
              album: (album != null && album.isNotEmpty) ? album : null,
              artworkUrl: (artworkUrl != null && artworkUrl.isNotEmpty)
                  ? artworkUrl
                  : null,
              durationSeconds: durationSec,
              isrc: (isrc != null && isrc.isNotEmpty) ? isrc : null,
            ));
          }
        }
      }
    } catch (e) {
      throw const FormatException(
          'Could not load this playlist. Check that it is public and try again.');
    }
    return results;
  }
}

class SpotifyPlaylistItem {
  final String title;
  final String artist;
  final String? album;
  final String? artworkUrl;
  final int? durationSeconds;
  final String? isrc;

  SpotifyPlaylistItem({
    required this.title,
    required this.artist,
    this.album,
    this.artworkUrl,
    this.durationSeconds,
    this.isrc,
  });
}
