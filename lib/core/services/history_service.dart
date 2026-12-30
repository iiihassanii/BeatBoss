import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'listening_stats.dart';
import '../utils/platform_helper.dart'; // compile-time conditional

class HistoryService with ChangeNotifier {
  static const String _fileName = 'dab_history.json';

  static const _statsFile = 'beatboss_listening_stats.json';
  final List<ListeningPlay> _plays = [];
  Future<void> _statsWrite = Future.value();

  ListeningSummary listeningSummary(int days, {DateTime? now}) =>
      summarizeListening(_plays, now: now ?? DateTime.now(), days: days);

  /// Read-only, in-memory counts for opted-in discovery. The stored stats
  /// contain title and artist only, so callers must skip ambiguous versions.
  Map<(String, String), ({int count, DateTime last})> localPlayCounts(
      DateTime now) {
    final cutoff = now.subtract(const Duration(days: 35));
    final counts = <(String, String), ({int count, DateTime last})>{};
    for (final play in _plays) {
      if (play.at.isBefore(cutoff) || play.at.isAfter(now)) continue;
      final key = (play.title.trim().toLowerCase(), play.artist.trim().toLowerCase());
      if (key.$1.isEmpty || key.$2.isEmpty) continue;
      final previous = counts[key];
      counts[key] = (
        count: (previous?.count ?? 0) + 1,
        last: previous == null || play.at.isAfter(previous.last)
            ? play.at : previous.last,
      );
    }
    return Map.unmodifiable(counts);
  }

  void recordListeningPlay(Track track, {String? artistPhoto}) {
    if (track.isPodcast) return;
    final now = DateTime.now();
    _plays.removeWhere(
        (play) => play.at.isBefore(now.subtract(const Duration(days: 35))));
    _plays.add(playFromTrack(track, now, artistPhoto: artistPhoto));
    if (_plays.length > 20000) _plays.removeRange(0, _plays.length - 20000);
    _persistStats();
    notifyListeners();
  }

  void _persistStats() {
    if (kIsWeb) return;
    _statsWrite = _statsWrite.then((_) async {
      try {
        final path = await PlatformHelper.getHistoryFilePath(_statsFile);
        if (path != null) {
          final pending = '$path.pending';
          await PlatformHelper.writeFile(pending, jsonEncode(_plays));
          await PlatformHelper.renameFile(pending, path);
        }
      } catch (e) {
        debugPrint('Could not save listening stats: $e');
      }
    });
  }

  Future<void> _loadStats() async {
    try {
      final path = await PlatformHelper.getHistoryFilePath(_statsFile);
      if (path == null) return;
      final raw = await PlatformHelper.readFile(path);
      if (raw == null) return;
      final parsed = jsonDecode(raw);
      if (parsed is List) {
        _plays.addAll(
            parsed.map(ListeningPlay.tryParse).whereType<ListeningPlay>());
      }
    } catch (e) {
      debugPrint('Could not load listening stats: $e');
    }
  }

  List<Track> _recentlyPlayed = [];
  List<String> _recentSearches = [];

  List<Track> get recentlyPlayed => _recentlyPlayed;
  List<String> get recentSearches => _recentSearches;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    if (!kIsWeb) await Future.wait([_load(), _loadStats()]);
    _initialized = true;
  }

  Future<void> addPlayed(Track track) async {
    _recentlyPlayed.removeWhere((t) => t.id == track.id);
    _recentlyPlayed.insert(0, track);
    if (_recentlyPlayed.length > 5) {
      _recentlyPlayed = _recentlyPlayed.sublist(0, 5);
    }
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<void> addSearch(String query) async {
    if (query.trim().isEmpty) return;
    _recentSearches.removeWhere((s) => s.toLowerCase() == query.toLowerCase());
    _recentSearches.insert(0, query);
    if (_recentSearches.length > 5) {
      _recentSearches = _recentSearches.sublist(0, 5);
    }
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<void> removeSearch(String query) async {
    _recentSearches.removeWhere((s) => s.toLowerCase() == query.toLowerCase());
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<void> clearSearchHistory() async {
    _recentSearches.clear();
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<void> clearHistory() async {
    _plays.clear();
    _persistStats();
    await _statsWrite;
    _recentlyPlayed.clear();
    _recentSearches.clear();
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<void> restoreFromBackup({
    List<dynamic>? recentlyPlayed,
    List<dynamic>? recentSearches,
  }) async {
    if (recentlyPlayed != null) {
      _recentlyPlayed = recentlyPlayed
          .whereType<Map>()
          .map((m) => Track.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    if (recentSearches != null) {
      _recentSearches = recentSearches.map((e) => e.toString()).toList();
    }
    notifyListeners();
    if (!kIsWeb) await _save();
  }

  Future<String?> _getFilePath() async {
    if (kIsWeb) return null;
    try {
      return PlatformHelper.getHistoryFilePath(_fileName);
    } catch (e) {
      print('Error getting path: $e');
      return null;
    }
  }

  Future<void> _save() async {
    try {
      final path = await _getFilePath();
      if (path == null) return;
      final data = {
        'recent_played': _recentlyPlayed.map((t) => t.toJson()).toList(),
        'recent_search': _recentSearches,
      };
      await PlatformHelper.writeFile(path, jsonEncode(data));
    } catch (e) {
      print('Error saving history: $e');
    }
  }

  Future<void> _load() async {
    try {
      final path = await _getFilePath();
      if (path == null) return;
      final content = await PlatformHelper.readFile(path);
      if (content == null) return;
      final data = jsonDecode(content);
      if (data is Map<String, dynamic>) {
        if (data['recent_played'] != null) {
          _recentlyPlayed = (data['recent_played'] as List)
              .map((item) => Track.fromJson(item))
              .toList();
        }
        if (data['recent_search'] != null) {
          _recentSearches = List<String>.from(data['recent_search']);
        }
      }
      notifyListeners();
    } catch (e) {
      print('Error loading history: $e');
    }
  }
}
