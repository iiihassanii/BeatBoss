import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../utils/hive/hive_provider.dart';
import 'package:file_picker/file_picker.dart';

import '../models/models.dart';
import '../utils/csv_playlist_codec.dart';
import '../utils/platform_helper.dart';
import 'addon_service.dart';

class PlaylistFolder {
  final String id;
  final String name;
  final String? coverPath;
  final List<String> playlistIds;

  const PlaylistFolder({
    required this.id,
    required this.name,
    this.coverPath,
    required this.playlistIds,
  });

  factory PlaylistFolder.fromJson(Map<String, dynamic> json) => PlaylistFolder(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? 'Folder',
        coverPath: json['coverPath'] as String?,
        playlistIds: ((json['playlistIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (coverPath != null && coverPath!.isNotEmpty) 'coverPath': coverPath,
        'playlistIds': playlistIds,
      };
}

class LocalLibraryService extends ChangeNotifier {
  static const String _metaBoxName = 'local_libraries_meta';
  static const String _tracksBoxName = 'local_library_tracks';
  static const String _favoritesBoxName = 'local_favorites';
  static const String _albumsBoxName = 'local_saved_albums';
  static const String _foldersMetaKey = '__playlist_folders__';
  static const String _orderMetaKey = '__playlist_order__';

  late Box _metaBox;
  late Box _tracksBox;
  late Box _favoritesBox;
  late Box _albumsBox;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;

    _metaBox = await Hive.openBox(_metaBoxName);
    _tracksBox = await Hive.openBox(_tracksBoxName);
    _favoritesBox = await Hive.openBox(_favoritesBoxName);
    _albumsBox = await Hive.openBox(_albumsBoxName);

    _initialized = true;
    notifyListeners();
  }

  void reloadFromStorage() {
    if (_initialized) notifyListeners();
  }

  // ========== LIBRARIES ==========

  List<MusicLibrary> getLibraries() {
    if (!_initialized) return [];

    final List<MusicLibrary> libs = [];
    for (final key in _metaBox.keys) {
      final library = _readLibrary(key);
      if (library != null) libs.add(library);
    }
    final order = _getRawOrder();
    if (order.isNotEmpty) {
      libs.sort((a, b) {
        final ia = order.indexOf(a.id);
        final ib = order.indexOf(b.id);
        if (ia == -1 && ib == -1) return a.name.compareTo(b.name);
        if (ia == -1) return 1;
        if (ib == -1) return -1;
        return ia.compareTo(ib);
      });
      return libs;
    }
    return libs..sort((a, b) => a.name.compareTo(b.name));
  }

  MusicLibrary? getLibrary(String libraryId) => _readLibrary(libraryId);

  MusicLibrary? _readLibrary(dynamic key) {
    final libraryId = key.toString();
    if (!_initialized || libraryId.startsWith('__')) return null;
    final data = _metaBox.get(key);
    if (data is! Map) return null;
    final tracks = _tracksBox.get(libraryId);
    return MusicLibrary(
      id: libraryId,
      name: data['name'] ?? 'Unnamed',
      trackCount: tracks is List ? tracks.length : 0,
    );
  }

  /// Read up to [limit] distinct stored covers without decoding a long playlist.
  List<String> getLibraryCovers(String libraryId, {int limit = 4}) {
    if (!_initialized || limit <= 0) return const [];
    final records = _tracksBox.get(libraryId);
    if (records is! List) return const [];
    final covers = <String>{};
    for (final record in records.whereType<Map>()) {
      final raw = record['albumCover'] ?? record['artworkURL'] ??
          record['artworkUrl'] ?? record['image'] ?? record['cover'];
      if (raw is String && raw.trim().isNotEmpty) {
        // Use the same cover sizing as the Library and Now Playing screens.
        final image = Track(id: '', title: '', artist: '', albumCover: raw.trim()).displayImage;
        covers.add(image);
        if (covers.length >= limit) break;
      }
    }
    return covers.toList(growable: false);
  }

  // Pinned shortcuts are separate from the canonical folder and reorder lists.
  static const _pinsKey = '__playlist_pins_v1__';

  List<String> get pinnedPlaylistIds {
    if (!_initialized) return const [];
    final raw = _metaBox.get(_pinsKey);
    if (raw is! List) return const [];
    return raw.whereType<String>().where((id) =>
        !id.startsWith('__') && _metaBox.containsKey(id)).toSet().toList();
  }

  Future<void> setPlaylistPinned(String id, bool pinned) async {
    if (_readLibrary(id) == null) return;
    final ids = pinnedPlaylistIds.where((v) => v != id).toList();
    if (pinned) ids.insert(0, id);
    await _metaBox.put(_pinsKey, ids);
    notifyListeners();
  }

  // ========== PLAYLIST FOLDERS & ORDERING ==========

  List<String> _getRawOrder() {
    if (!_initialized) return [];
    final raw = _metaBox.get(_orderMetaKey);
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<void> _saveRawOrder(List<String> order) async {
    await _metaBox.put(_orderMetaKey, order);
  }

  List<PlaylistFolder> getFolders() {
    if (!_initialized) return [];
    final raw = _metaBox.get(_foldersMetaKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => PlaylistFolder.fromJson(Map<String, dynamic>.from(m)))
          .where((f) => f.id.isNotEmpty)
          .toList();
    }
    return [];
  }

  Future<void> _saveFolders(List<PlaylistFolder> folders) async {
    await _metaBox.put(
      _foldersMetaKey,
      folders.map((f) => f.toJson()).toList(),
    );
  }

  /// Returns ordered top-level entries for the Local Playlists view:
  /// folders and ungrouped playlists. (`getLibraries()` still returns all
  /// playlists flat for "Add to playlist" pickers.)
  List<({bool isFolder, PlaylistFolder? folder, MusicLibrary? playlist})>
      getTopLevelPlaylistEntries() {
    final allLibs = getLibraries();
    final libById = {for (final l in allLibs) l.id: l};
    final folders = getFolders();
    final folderedIds = <String>{
      for (final f in folders) ...f.playlistIds,
    };

    final entryById =
        <String, ({bool isFolder, PlaylistFolder? folder, MusicLibrary? playlist})>{};
    for (final f in folders) {
      final validCount = f.playlistIds.where(libById.containsKey).length;
      if (validCount > 0) {
        entryById[f.id] = (isFolder: true, folder: f, playlist: null);
      }
    }
    for (final l in allLibs) {
      if (!folderedIds.contains(l.id)) {
        entryById[l.id] = (isFolder: false, folder: null, playlist: l);
      }
    }

    final savedOrder = _getRawOrder();
    final result =
        <({bool isFolder, PlaylistFolder? folder, MusicLibrary? playlist})>[];
    final seen = <String>{};
    for (final id in savedOrder) {
      final item = entryById[id];
      if (item != null && seen.add(id)) {
        result.add(item);
      }
    }
    for (final entry in entryById.entries) {
      if (seen.add(entry.key)) {
        result.add(entry.value);
      }
    }
    return result;
  }

  Future<void> reorderTopLevelPlaylists(int oldIndex, int newIndex) async {
    final entries = getTopLevelPlaylistEntries();
    if (oldIndex < 0 || oldIndex >= entries.length) return;
    if (newIndex > oldIndex) newIndex--;
    if (newIndex < 0 || newIndex >= entries.length) return;
    final ids = [
      for (final e in entries) e.isFolder ? e.folder!.id : e.playlist!.id,
    ];
    final moved = ids.removeAt(oldIndex);
    ids.insert(newIndex, moved);
    await _saveRawOrder(ids);
    notifyListeners();
  }

  Future<void> reorderFolderPlaylists(
      String folderId, int oldIndex, int newIndex) async {
    final folders = getFolders();
    final idx = folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return;
    final f = folders[idx];
    final ids = List<String>.from(f.playlistIds);
    if (oldIndex < 0 || oldIndex >= ids.length) return;
    if (newIndex > oldIndex) newIndex--;
    if (newIndex < 0 || newIndex >= ids.length) return;
    final moved = ids.removeAt(oldIndex);
    ids.insert(newIndex, moved);
    folders[idx] = PlaylistFolder(
      id: f.id,
      name: f.name,
      coverPath: f.coverPath,
      playlistIds: ids,
    );
    await _saveFolders(folders);
    notifyListeners();
  }

  Future<PlaylistFolder> createFolderFromPlaylists(
    String draggedPlaylistId,
    String targetPlaylistId, {
    String name = 'New Folder',
  }) async {
    final folders = getFolders();
    // Capture the drop target before the new folder hides both playlists.
    final entries = getTopLevelPlaylistEntries();
    // Ensure neither playlist remains inside another folder.
    for (var i = 0; i < folders.length; i++) {
      final f = folders[i];
      if (f.playlistIds.contains(draggedPlaylistId) ||
          f.playlistIds.contains(targetPlaylistId)) {
        final nextIds = f.playlistIds
            .where((id) => id != draggedPlaylistId && id != targetPlaylistId)
            .toList();
        folders[i] = PlaylistFolder(
          id: f.id,
          name: f.name,
          coverPath: f.coverPath,
          playlistIds: nextIds,
        );
      }
    }
    folders.removeWhere((f) => f.playlistIds.isEmpty);

    final newFolder = PlaylistFolder(
      id: 'folder_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      playlistIds: [targetPlaylistId, draggedPlaylistId],
    );
    final survivingFolders = folders.map((folder) => folder.id).toSet();
    final order = <String>[];
    for (final entry in entries) {
      if (entry.isFolder) {
        final id = entry.folder!.id;
        if (survivingFolders.contains(id)) order.add(id);
      } else {
        final id = entry.playlist!.id;
        if (id == targetPlaylistId) {
          order.add(newFolder.id);
        } else if (id != draggedPlaylistId) {
          order.add(id);
        }
      }
    }
    if (!order.contains(newFolder.id)) order.add(newFolder.id);
    folders.add(newFolder);
    await _metaBox.putAll({
      _foldersMetaKey: folders.map((folder) => folder.toJson()).toList(),
      _orderMetaKey: order,
    });
    notifyListeners();
    return newFolder;
  }

  Future<void> movePlaylistToFolder(String playlistId, String folderId) async {
    final folders = getFolders();
    final targetIdx = folders.indexWhere((f) => f.id == folderId);
    if (targetIdx < 0 || _readLibrary(playlistId) == null) return;

    final entries = getTopLevelPlaylistEntries();
    var changed = false;
    for (var i = 0; i < folders.length; i++) {
      final f = folders[i];
      final ids = <String>[];
      var included = false;
      for (final id in f.playlistIds) {
        if (id != playlistId) {
          ids.add(id);
        } else if (i == targetIdx && !included) {
          ids.add(id);
          included = true;
        }
      }
      if (i == targetIdx && !included) ids.add(playlistId);
      if (listEquals(ids, f.playlistIds)) continue;
      changed = true;
      folders[i] = PlaylistFolder(
        id: f.id,
        name: f.name,
        coverPath: f.coverPath,
        playlistIds: ids,
      );
    }
    if (!changed) return;
    folders.removeWhere((f) => f.playlistIds.isEmpty);

    // Resolve the visible rows before persisting, so the final member
    // leaving a folder also removes its row from legacy saved orders.
    final surviving = folders.map((f) => f.id).toSet();
    final order = <String>[];
    for (final row in entries) {
      if (row.isFolder) {
        final id = row.folder!.id;
        if (surviving.contains(id)) order.add(id);
      } else if (row.playlist!.id != playlistId) {
        order.add(row.playlist!.id);
      }
    }
    if (!order.contains(folderId)) order.add(folderId);
    await _metaBox.putAll({
      _foldersMetaKey: folders.map((folder) => folder.toJson()).toList(),
      _orderMetaKey: order,
    });
    notifyListeners();
  }

  Future<void> removePlaylistFromFolder(
      String playlistId, String folderId) async {
    final folders = getFolders();
    final idx = folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return;
    final f = folders[idx];
    final remaining = f.playlistIds.where((id) => id != playlistId).toList();
    final order = _getRawOrder();
    final fPos = order.indexOf(folderId);

    if (remaining.isEmpty) {
      folders.removeAt(idx);
      if (fPos >= 0) {
        order[fPos] = playlistId;
      } else {
        order.add(playlistId);
      }
    } else {
      folders[idx] = PlaylistFolder(
        id: f.id,
        name: f.name,
        coverPath: f.coverPath,
        playlistIds: remaining,
      );
      if (!order.contains(playlistId)) {
        if (fPos >= 0) {
          order.insert(fPos + 1, playlistId);
        } else {
          order.add(playlistId);
        }
      }
    }
    await _saveFolders(folders);
    await _saveRawOrder(order);
    notifyListeners();
  }

  Future<void> renameFolder(String folderId, String newName) async {
    final folders = getFolders();
    final idx = folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return;
    final f = folders[idx];
    folders[idx] = PlaylistFolder(
      id: f.id,
      name: newName,
      coverPath: f.coverPath,
      playlistIds: f.playlistIds,
    );
    await _saveFolders(folders);
    notifyListeners();
  }

  Future<void> setFolderArtwork(String folderId, String? coverPath) async {
    final folders = getFolders();
    final idx = folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return;
    final f = folders[idx];
    folders[idx] = PlaylistFolder(
      id: f.id,
      name: f.name,
      coverPath: (coverPath == null || coverPath.isEmpty) ? null : coverPath,
      playlistIds: f.playlistIds,
    );
    await _saveFolders(folders);
    notifyListeners();
  }

  Future<void> disbandFolder(String folderId) async {
    final folders = getFolders();
    final idx = folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return;
    // Older saves can have a partial order or repeated folder IDs. Expand
    // the row in place using the same resolved order the user saw.
    final entries = getTopLevelPlaylistEntries();
    final removed = folders.removeAt(idx);
    final stillGrouped = {for (final f in folders) ...f.playlistIds};
    final order = <String>{};
    for (final entry in entries) {
      if (entry.folder?.id == folderId) {
        for (final id in removed.playlistIds) {
          if (!stillGrouped.contains(id) && _readLibrary(id) != null) {
            order.add(id);
          }
        }
      } else {
        order.add(entry.folder?.id ?? entry.playlist!.id);
      }
    }
    await _metaBox.putAll({
      _foldersMetaKey: folders.map((folder) => folder.toJson()).toList(),
      _orderMetaKey: order.toList(),
    });
    notifyListeners();
  }

  Future<MusicLibrary> createLibrary(String name) async {
    final id = 'local_${DateTime.now().millisecondsSinceEpoch}';

    await _metaBox.put(id, {'name': name});
    await _tracksBox.put(id, []); // Initialize empty track list

    notifyListeners();
    return MusicLibrary(id: id, name: name, trackCount: 0);
  }

  /// Capture the entire queue in playback order, including repeated occurrences.
  /// Publish the playlist only after all track references have been persisted.
  Future<MusicLibrary> saveQueuePlaylist(String name, List<Track> entries) async {
    final title = name.trim();
    if (!_initialized || title.isEmpty || entries.isEmpty) {
      throw StateError('No queue or library available');
    }
    final tracks = entries.map((entry) => entry.toJson()).toList();
    final prefix = 'local_queue_${DateTime.now().microsecondsSinceEpoch}';
    var id = prefix;
    var suffix = 0;
    while (_metaBox.containsKey(id) || _tracksBox.containsKey(id)) {
      id = '${prefix}_${++suffix}';
    }
    await _tracksBox.put(id, tracks);
    try {
      await _metaBox.put(id, {'name': title});
    } catch (_) {
      await _tracksBox.delete(id);
      rethrow;
    }
    notifyListeners();
    return MusicLibrary(id: id, name: title, trackCount: tracks.length);
  }

  /// Copy playlist records, keeping references to the original media files.
  /// A copy is a top-level local playlist, even if the source is in a folder.
  Future<MusicLibrary?> duplicateLibrary(String sourceId, String name) async {
    final title = name.trim();
    if (title.isEmpty || _readLibrary(sourceId) == null) return null;
    final source = _tracksBox.get(sourceId, defaultValue: const []);
    if (source is! List || source.any((row) => row is! Map)) return null;
    final tracks = [
      for (final row in source) Map<String, dynamic>.from(row as Map),
    ];
    final cover = getLibraryArtwork(sourceId);
    final prefix = 'local_copy_${DateTime.now().microsecondsSinceEpoch}';
    var id = prefix;
    var suffix = 0;
    while (_metaBox.containsKey(id) || _tracksBox.containsKey(id)) {
      id = '${prefix}_${++suffix}';
    }

    // Publish only after the independent track list has been written.
    await _tracksBox.put(id, tracks);
    try {
      final order = <String>[];
      for (final row in getTopLevelPlaylistEntries()) {
        order.add(row.folder?.id ?? row.playlist!.id);
        if (row.playlist?.id == sourceId ||
            (row.folder?.playlistIds.contains(sourceId) ?? false)) {
          if (!order.contains(id)) order.add(id);
        }
      }
      if (!order.contains(id)) order.add(id);
      await _metaBox.putAll({
        id: {'name': title, if (cover != null) 'coverPath': cover},
        _orderMetaKey: order,
      });
    } catch (_) {
      await _tracksBox.delete(id);
      rethrow;
    }
    notifyListeners();
    return MusicLibrary(id: id, name: title, trackCount: tracks.length);
  }

  Future<bool> updateLibrary(String libraryId, String newName) async {
    if (!_metaBox.containsKey(libraryId)) return false;

    final existing = Map<String, dynamic>.from(
        (_metaBox.get(libraryId) as Map?) ?? const {});
    existing['name'] = newName;
    await _metaBox.put(libraryId, existing);
    notifyListeners();
    return true;
  }

  String? getLibraryArtwork(String libraryId) {
    if (!_initialized) return null;
    final data = _metaBox.get(libraryId);
    if (data is Map) {
      final path = data['coverPath'] as String?;
      if (path != null && path.isNotEmpty) return path;
    }
    return null;
  }

  Future<bool> setLibraryArtwork(String libraryId, String? coverPath) async {
    if (!_initialized || !_metaBox.containsKey(libraryId)) return false;
    final existing = Map<String, dynamic>.from(
        (_metaBox.get(libraryId) as Map?) ?? const {});
    if (coverPath == null || coverPath.isEmpty) {
      existing.remove('coverPath');
    } else {
      existing['coverPath'] = coverPath;
    }
    await _metaBox.put(libraryId, existing);
    notifyListeners();
    return true;
  }

  Future<bool> deleteLibrary(String libraryId) async {
    // Folder/order records share this box but are never playlist IDs.
    if (_readLibrary(libraryId) == null) return false;

    if (pinnedPlaylistIds.contains(libraryId)) {
      await _metaBox.put(_pinsKey, pinnedPlaylistIds.where((id) => id != libraryId).toList());
    }
    await _metaBox.delete(libraryId);
    await _tracksBox.delete(libraryId);

    final folders = getFolders();
    var foldersChanged = false;
    final removedRows = <String>{libraryId};
    for (var i = 0; i < folders.length; i++) {
      final f = folders[i];
      if (f.playlistIds.contains(libraryId)) {
        foldersChanged = true;
        final remaining = f.playlistIds.where((id) => id != libraryId).toList();
        if (remaining.isEmpty) removedRows.add(f.id);
        folders[i] = PlaylistFolder(
          id: f.id,
          name: f.name,
          coverPath: f.coverPath,
          playlistIds: remaining,
        );
      }
    }
    // Legacy orders may list the same row several times. Keep unrelated
    // rows in their original order and remove every deleted occurrence.
    final order = _getRawOrder();
    final cleaned = order.where((id) => !removedRows.contains(id)).toList();
    if (foldersChanged || cleaned.length != order.length) {
      await _metaBox.putAll({
        if (foldersChanged)
          _foldersMetaKey: [
            for (final folder in folders)
              if (!removedRows.contains(folder.id)) folder.toJson(),
          ],
        if (cleaned.length != order.length) _orderMetaKey: cleaned,
      });
    }

    notifyListeners();
    return true;
  }

  // ========== TRACKS ==========

  List<Track> getLibraryTracks(String libraryId) {
    if (!_initialized) return [];

    final tracksData = _tracksBox.get(libraryId);
    if (tracksData != null && tracksData is List) {
      return tracksData
          .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<bool> addTrackToLibrary(String libraryId, Track track) async {
    if (!_initialized || !_tracksBox.containsKey(libraryId)) return false;

    final List<dynamic> currentTracks = _tracksBox.get(libraryId) ?? [];

    // Avoid duplicates by ID
    if (currentTracks.any((t) => t['id'] == track.id)) {
      return true; // Already exists
    }

    currentTracks.add(track.toJson());
    await _tracksBox.put(libraryId, currentTracks);

    notifyListeners();
    return true;
  }

  // ========== FAVOURITES ==========

  List<Track> getFavourites() {
    if (!_initialized) return [];
    final List<dynamic> favs = _favoritesBox.values.toList();
    return favs
        .map((e) => Track.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  bool isFavourite(String trackId) {
    if (!_initialized) return false;
    return _favoritesBox.containsKey(trackId);
  }

  Future<void> toggleFavourite(Track track,
      {AddonService? addonService}) async {
    if (!_initialized) return;
    bool isAdding = true;
    if (_favoritesBox.containsKey(track.id)) {
      await _favoritesBox.delete(track.id);
      isAdding = false;
    } else {
      await _favoritesBox.put(track.id, track.toJson());
    }
    notifyListeners();

    if (addonService != null &&
        (addonService.supportsSync || addonService.supportsLibrary)) {
      // Background sync to cloud via helper
      addonService.syncFavouritesCloud(track, isAdding);
    }
  }

  Future<bool> removeTrackFromLibrary(String libraryId, String trackId) async {
    if (!_initialized || !_tracksBox.containsKey(libraryId)) return false;

    final List<dynamic> currentTracks = _tracksBox.get(libraryId) ?? [];

    final initialLength = currentTracks.length;
    currentTracks.removeWhere((t) => t['id'] == trackId);

    if (currentTracks.length != initialLength) {
      await _tracksBox.put(libraryId, currentTracks);
      notifyListeners();
      return true;
    }

    return false;
  }

  // ========== EXPORT / IMPORT ==========

  Future<String?> exportLibraries() async {
    if (!_initialized) return null;

    final Map<String, dynamic> exportData = {
      'version': 1,
      'libraries': [],
    };

    final libs = getLibraries();
    for (var lib in libs) {
      final tracks = getLibraryTracks(lib.id);
      exportData['libraries'].add({
        'id': lib.id,
        'name': lib.name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      });
    }

    final jsonString = jsonEncode(exportData);

    try {
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Please select an output file:',
        fileName: 'beatboss_libraries.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (outputFile == null) return null; // Cancelled

      await PlatformHelper.writeFile(outputFile, jsonString);
      return outputFile;
    } catch (e) {
      print('Export error: $e');
      return null;
    }
  }

  Future<String?> exportPlaylistCsv(
    String playlistName,
    List<Track> tracks,
  ) async {
    try {
      final csv = CsvPlaylistCodec.encodeTracks(tracks);
      final safeName = playlistName
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final fileName = '${safeName.isEmpty ? 'playlist' : safeName}.csv';
      final outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Export playlist as CSV:',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (outputFile == null) return null;
      await PlatformHelper.writeFile(outputFile, csv);
      return outputFile;
    } catch (e) {
      print('CSV export error: $e');
      return null;
    }
  }

  Future<String?> exportLibrariesCsv() async {
    if (!_initialized) return null;
    try {
      final buf = StringBuffer();
      buf.writeln('Playlist,Title,Artist,Album,Duration,ISRC');
      for (final lib in getLibraries()) {
        final tracks = getLibraryTracks(lib.id);
        final encoded =
            CsvPlaylistCodec.encodeTracks(tracks, playlistName: lib.name);
        final lines = const LineSplitter().convert(encoded);
        for (var i = 1; i < lines.length; i++) {
          buf.writeln(lines[i]);
        }
      }
      final outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Export all playlists as CSV:',
        fileName: 'beatboss_playlists.csv',
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (outputFile == null) return null;
      await PlatformHelper.writeFile(outputFile, buf.toString());
      return outputFile;
    } catch (e) {
      print('CSV export error: $e');
      return null;
    }
  }

  Future<int> importLibraries() async {
    if (!_initialized) return 0;

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select library export file:',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        final jsonString = await PlatformHelper.readFile(result.files.single.path!);
        if (jsonString == null) return 0;
        final exportData = jsonDecode(jsonString);

        if (exportData['version'] == 1 && exportData['libraries'] is List) {
          int importedCount = 0;
          final List<dynamic> libraries = exportData['libraries'];

          for (var libData in libraries) {
            String libId = libData['id'] ??
                'local_${DateTime.now().millisecondsSinceEpoch}_$importedCount';
            String libName = libData['name'] ?? 'Imported Library';
            List<dynamic> tracksData = libData['tracks'] ?? [];

            // Prevent overwriting existing by appending if name exists?
            // Actually, keep original ID to allow syncing
            await _metaBox.put(libId, {'name': libName});

            // Merge tracks
            List<dynamic> existingTracks = _tracksBox.get(libId) ?? [];
            for (var trackMap in tracksData) {
              if (trackMap is Map<String, dynamic>) {
                // simple duplicate check
                if (!existingTracks.any((t) => t['id'] == trackMap['id'])) {
                  existingTracks.add(trackMap);
                }
              }
            }
            await _tracksBox.put(libId, existingTracks);
            importedCount++;
          }

          notifyListeners();
          return importedCount;
        }
      }
    } catch (e) {
      print('Import error: $e');
    }
    return 0; // Error or cancelled
  }

  // ========== SAVED ALBUMS ==========

  bool isAlbumSaved(String albumId) {
    if (!_initialized) return false;
    return _albumsBox.containsKey(albumId);
  }

  List<Map<String, dynamic>> getSavedAlbums() {
    if (!_initialized) return [];
    final list = <Map<String, dynamic>>[];
    for (final key in _albumsBox.keys) {
      final raw = _albumsBox.get(key);
      if (raw is Map) {
        list.add(Map<String, dynamic>.from(raw));
      }
    }
    list.sort((a, b) =>
        ((b['savedAt'] as int?) ?? 0).compareTo((a['savedAt'] as int?) ?? 0));
    return list;
  }

  Future<void> saveAlbum({
    required String id,
    required String addonId,
    required String title,
    String? artist,
    String? artworkUrl,
    required List<Track> tracks,
  }) async {
    if (!_initialized) return;
    await _albumsBox.put(id, {
      'id': id,
      'addonId': addonId,
      'title': title,
      'artist': artist,
      'artworkUrl': artworkUrl,
      'savedAt': DateTime.now().millisecondsSinceEpoch,
      'tracks': tracks.map((t) => t.toJson()).toList(),
    });
    notifyListeners();
  }

  Future<void> removeSavedAlbum(String albumId) async {
    if (!_initialized) return;
    await _albumsBox.delete(albumId);
    notifyListeners();
  }
}
