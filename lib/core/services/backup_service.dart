import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/models.dart';
import '../utils/hive/hive_provider.dart';
import 'addon_service.dart';
import 'history_service.dart';
import 'js_plugin_service.dart';
import 'local_library_service.dart';
import 'settings_service.dart';

class BbdatBackupPreview {
  final DateTime? exportedAt;
  final bool hasLibraries;
  final bool hasAddons;
  final bool hasUserData;
  Map? get history {
    final source = sections['history'] ?? sections['userData'];
    if (source is! Map || (!source.containsKey('recentlyPlayed') &&
        !source.containsKey('recentSearches'))) return null;
    return source;
  }

  bool get hasHistory => history != null;
  final Map<String, dynamic> sections;

  const BbdatBackupPreview({
    required this.exportedAt,
    required this.hasLibraries,
    required this.hasAddons,
    required this.hasUserData,
    required this.sections,
  });
}

/// Exports and imports BeatBoss `.bbdat` backup archives (GZip-compressed JSON)
/// containing selectable Libraries, Addons/Plugins, and Saved User Data.
class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  static const String _formatTag = 'beatboss_backup';
  // Older readers clear omitted device-only settings when replacing a scope.
  // Require a reader that knows the new exclusion rules before any writes.
  static const int _formatVersion = 2;

  static const _settingsBoxName = 'beatboss_settings';
  static const _libMetaBoxName = 'local_libraries_meta';
  static const _libTracksBoxName = 'local_library_tracks';
  static const _libFavsBoxName = 'local_favorites';
  static const _libAlbumsBoxName = 'local_saved_albums';
  static const _jsPluginsBoxName = 'js_plugins_box';


  static const Set<String> _addonSettingsExactKeys = {
    'addons_list',
    'installed_addons',
    'active_addon_id',
    'removed_builtins',
    'removed_builtin_addons',
    'addon_display_names',
    'addon_notifications_enabled',
    'disabled_addons',
    'disabled_addon_catalog_shelves',
  };

  /// Device/OS-specific download & cache path keys that must not be exported
  /// or overwritten across devices.
  static const Set<String> _excludedDeviceKeys = {
    'user', // serialized account includes the bearer token
    'private_listening_v1',
    'play_history', // legacy history must not travel inside preferences
    SettingsService.appearanceStage,
    SettingsService.individualDownloadsKey,
    'download_location',
    'downloaded_tracks',
    'downloaded_tracks_meta',
    'downloaded_playlists',
    'hrir_path',
    'stream_cache_index',
    'custom_fonts',
  };

  static bool _isAddonSettingsKey(String k) =>
      _addonSettingsExactKeys.contains(k) ||
      k.startsWith('addon_') ||
      k.startsWith('addonSettings_');

  // Keep opaque provider configuration (including API keys) device-local.
  static bool _portableAddonKey(String k) =>
      _isAddonSettingsKey(k) && !k.startsWith('addon_settings_') &&
      !k.startsWith('addonSettings_') && !_privateKey(k);

  static bool _privateKey(String k) => RegExp(
      r'token|password|secret|credential|api[_-]?key|cookie|auth[_-]?header',
      caseSensitive: false).hasMatch(k);

  static bool _isUserDataSettingsKey(String k) =>
      !_isAddonSettingsKey(k) && !_excludedDeviceKeys.contains(k) && !_privateKey(k);

  Future<Box> _openBox(String name) async {
    return Hive.isBoxOpen(name) ? Hive.box(name) : await Hive.openBox(name);
  }

  Map<String, dynamic> _dumpBox(
    Box box, {
    bool Function(String key)? filter,
  }) {
    final out = <String, dynamic>{};
    for (final key in box.keys) {
      final k = key.toString();
      if (filter != null && !filter(k)) continue;
      final val = box.get(key);
      out[k] = _jsonSafe(val);
    }
    return out;
  }

  dynamic _jsonSafe(dynamic v) {
    if (v == null || v is bool || v is num || v is String) return v;
    if (v is List) return v.map(_jsonSafe).toList();
    if (v is Map) {
      return v.map((k, val) => MapEntry(k.toString(), _jsonSafe(val)));
    }
    return v.toString();
  }

  Future<Uint8List> exportToBytes({
    required bool includeLibraries,
    required bool includeAddons,
    required bool includeUserData,
    bool? includeHistory,
    HistoryService? historyService,
  }) async {
    final sections = <String, dynamic>{};

    if (includeLibraries) {
      final metaBox = await _openBox(_libMetaBoxName);
      final tracksBox = await _openBox(_libTracksBoxName);
      final favsBox = await _openBox(_libFavsBoxName);
      final albumsBox = await _openBox(_libAlbumsBoxName);
      sections['libraries'] = {
        'meta': _dumpBox(metaBox),
        'tracks': _dumpBox(tracksBox),
        'favorites': _dumpBox(favsBox),
        'albums': _dumpBox(albumsBox),
      };
    }

    if (includeAddons) {
      final settingsBox = await _openBox(_settingsBoxName);
      final jsPluginsBox = await _openBox(_jsPluginsBoxName);

      sections['addons'] = {
        'settings': _dumpBox(settingsBox, filter: _portableAddonKey),
        'jsPlugins': _dumpBox(jsPluginsBox),
        'jsPluginStorage': <String, dynamic>{},
        'storagePolicy': 'deviceOnly',
      };
    }

    if (includeUserData) {
      final settingsBox = await _openBox(_settingsBoxName);
      sections['userData'] = {
        'settings': _dumpBox(
          settingsBox,
          filter: _isUserDataSettingsKey,
        ),
      };
    }

    if ((includeHistory ?? includeUserData) && historyService != null) {
      sections['history'] = {
        'recentlyPlayed': historyService.recentlyPlayed.map((t) => t.toJson()).toList(),
        'recentSearches': List<String>.from(historyService.recentSearches),
      };
    }

    final payload = <String, dynamic>{
      'format': _formatTag,
      'version': (includeAddons || includeUserData || sections.containsKey('history')) ? _formatVersion : 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'sections': sections,
    };

    final jsonBytes = utf8.encode(jsonEncode(payload));
    final gz = GZipEncoder().encode(jsonBytes);
    if (gz == null) {
      throw Exception('Failed to compress backup data');
    }
    return Uint8List.fromList(gz);
  }

  BbdatBackupPreview parseBytes(Uint8List bytes) {
    List<int> raw;
    try {
      raw = GZipDecoder().decodeBytes(bytes);
    } catch (_) {
      // Allow plain JSON .bbdat as fallback
      raw = bytes;
    }
    final decoded = jsonDecode(utf8.decode(raw));
    if (decoded is! Map || decoded['format'] != _formatTag) {
      throw Exception('Invalid .bbdat backup file');
    }
    if (decoded['version'] != 1 && decoded['version'] != _formatVersion) {
      throw const FormatException('Unsupported BeatBoss backup version');
    }
    final sections = decoded['sections'] is Map
        ? Map<String, dynamic>.from(decoded['sections'] as Map)
        : const <String, dynamic>{};

    return BbdatBackupPreview(
      exportedAt: DateTime.tryParse(decoded['exportedAt']?.toString() ?? ''),
      hasLibraries: sections['libraries'] is Map,
      hasAddons: sections['addons'] is Map,
      hasUserData: sections['userData'] is Map,
      sections: sections,
    );
  }

  Future<void> restoreFromPreview(
    BbdatBackupPreview preview, {
    required bool restoreLibraries,
    required bool restoreAddons,
    required bool restoreUserData,
    bool? restoreHistory,
    required SettingsService settingsService,
    required LocalLibraryService localLibraryService,
    required AddonService addonService,
    HistoryService? historyService,
  }) async {
    // Check every selected scope before the first box can be modified.
    Map requireMap(dynamic value) {
      if (value is! Map || value.keys.any((key) => key is! String)) {
        throw const FormatException('Incomplete backup section');
      }
      return value;
    }

    if (restoreLibraries) {
      final lib = requireMap(preview.sections['libraries']);
      for (final key in ['meta', 'tracks', 'favorites', 'albums']) {
        requireMap(lib[key]);
      }
    }
    if (restoreAddons) {
      final addons = requireMap(preview.sections['addons']);
      for (final key in ['settings', 'jsPlugins', 'jsPluginStorage']) {
        requireMap(addons[key]);
      }
    }
    if (restoreUserData) {
      final data = requireMap(preview.sections['userData']);
      final values = requireMap(data['settings']);
      settingsService.validateAppearanceBackup(values);
      if (values.containsKey('ui_style') && values['ui_style'] is! String) {
        throw const FormatException('Invalid backup settings');
      }
    }
    final history = (restoreHistory ?? restoreUserData) ? preview.history : null;
    if (restoreHistory == true && (history == null || historyService == null)) {
      throw const FormatException('History unavailable');
    }
    if (history != null) {
      final searches = history['recentSearches'];
      final plays = history['recentlyPlayed'];
      if ((searches != null && (searches is! List || searches.any((s) => s is! String))) ||
          (plays != null && plays is! List)) {
        throw const FormatException('Invalid backup history');
      }
      for (final entry in plays as List? ?? const []) {
        Track.fromJson(Map<String, dynamic>.from(requireMap(entry)));
      }
    }

    if (restoreLibraries && preview.sections['libraries'] is Map) {
      final lib = Map<String, dynamic>.from(
          preview.sections['libraries'] as Map);
      await _restoreBox(_libMetaBoxName, lib['meta']);
      await _restoreBox(_libTracksBoxName, lib['tracks']);
      await _restoreBox(_libFavsBoxName, lib['favorites']);
      await _restoreBox(_libAlbumsBoxName, lib['albums']);
      localLibraryService.reloadFromStorage();
    }

    if (restoreAddons && preview.sections['addons'] is Map) {
      final addons =
          Map<String, dynamic>.from(preview.sections['addons'] as Map);
      final settingsBox = await _openBox(_settingsBoxName);
      final oldAddonKeys = settingsBox.keys
          .where((k) => _portableAddonKey(k.toString()))
          .toList(growable: false);
      await settingsBox.deleteAll(oldAddonKeys);
      if (addons['settings'] is Map) {
        final map = Map<String, dynamic>.from(addons['settings'] as Map);
        for (final entry in map.entries) {
          if (!_portableAddonKey(entry.key)) continue;
          await settingsBox.put(entry.key, entry.value);
        }
      }
      await _restoreBox(_jsPluginsBoxName, addons['jsPlugins']);
      // Even a legacy export must never replace private plugin storage.
      await JsPluginService.instance.init(
        settingsService: settingsService,
        addonService: addonService,
      );
      await addonService.initAddons();
    }

    if (restoreUserData && preview.sections['userData'] is Map) {
      final userData =
          Map<String, dynamic>.from(preview.sections['userData'] as Map);
      final settingsBox = await _openBox(_settingsBoxName);
      final oldUserKeys = settingsBox.keys
          .where((k) => _isUserDataSettingsKey(k.toString()))
          .toList(growable: false);
      await settingsBox.deleteAll(oldUserKeys);
      if (userData['settings'] is Map) {
        final map = Map<String, dynamic>.from(userData['settings'] as Map);
        for (final entry in map.entries) {
          if (!_isUserDataSettingsKey(entry.key)) continue;
          await settingsBox.put(entry.key, entry.value);
        }
      }
      await settingsService.reloadFromStorage();
    }
    if (history != null && historyService != null) {
      await historyService.restoreFromBackup(
        recentlyPlayed: history['recentlyPlayed'] as List?,
        recentSearches: history['recentSearches'] as List?,
      );
    }
  }

  Future<void> _restoreBox(String boxName, dynamic rawMap) async {
    final box = await _openBox(boxName);
    await box.clear();
    if (rawMap is Map) {
      for (final entry in rawMap.entries) {
        await box.put(entry.key.toString(), entry.value);
      }
    }
  }
}

