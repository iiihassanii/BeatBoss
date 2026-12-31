import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'dart:async';

import 'settings_service.dart';
import 'stream_cache_service.dart';
import 'transfer_scheduler.dart';
import '../models/models.dart';
import '../utils/platform_helper.dart'; // compile-time conditional

// Native-only imports (not compiled on web)
import 'download_manager_native.dart'
    if (dart.library.js_interop) 'download_manager_web.dart' as _dm;

enum DownloadFailureStage { storage, source, transfer, library }

class DownloadManagerService extends ChangeNotifier {
  static const MethodChannel _notifChannel =
      MethodChannel('com.beatboss.app/downloads');
  final SettingsService _settingsService;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  /// Transfers waiting for a slot, in priority order, at most two at a time.
  final TransferScheduler transfers = TransferScheduler(maxConcurrent: 2);

  /// How many times one track may be attempted before the app stops trying.
  final TransferRetryBudget retryBudget = TransferRetryBudget();

  // Active downloads: trackId -> progress (0-100)
  final Map<String, double> _activeDownloads = {};
  final Map<String, int> _lastNotifPercent = {};
  final Map<String, CancelToken> _cancelTokens = {};
  final Map<String, String> _lastErrors = {};
  final Map<String, int> _lastHttpStatuses = {};
  final Map<String, DownloadFailureStage> _lastFailureStages = {};

  void _notifyProgress(String trackId, String title, String artist, int pct) {
    if (kIsWeb || !PlatformHelper.isAndroid) return;
    final prev = _lastNotifPercent[trackId];
    if (prev != null && pct < 100 && (pct - prev).abs() < 2) return;
    _lastNotifPercent[trackId] = pct;
    _notifChannel.invokeMethod('showProgress', {
      'id': trackId,
      'title': title,
      'subtitle': artist,
      'progress': pct.clamp(0, 100),
    }).catchError((_) {});
  }

  void _notifyComplete(
    String trackId,
    String title, {
    required bool success,
    String? message,
  }) {
    _lastNotifPercent.remove(trackId);
    if (kIsWeb || !PlatformHelper.isAndroid) return;
    _notifChannel.invokeMethod('complete', {
      'id': trackId,
      'title': title,
      'success': success,
      if (message != null) 'message': message,
    }).catchError((_) {});
  }

  void _notifyCancel(String trackId) {
    _lastNotifPercent.remove(trackId);
    if (kIsWeb || !PlatformHelper.isAndroid) return;
    _notifChannel.invokeMethod('cancel', {'id': trackId}).catchError((_) {});
  }

  Map<String, double> get activeDownloads => Map.unmodifiable(_activeDownloads);
  bool get hasActiveDownloads => _activeDownloads.isNotEmpty;
  String? getError(String trackId) => _lastErrors[trackId];
  int? getHttpFailureStatus(String trackId) => _lastHttpStatuses[trackId];
  DownloadFailureStage? getFailureStage(String trackId) =>
      _lastFailureStages[trackId];

  void _recordFailure(String trackId, Object error, DownloadFailureStage stage) {
    _lastFailureStages[trackId] = stage;
    final status = error is DioException ? error.response?.statusCode : null;
    if (status != null && status >= 400 && status <= 599) {
      _lastHttpStatuses[trackId] = status;
    }
  }

  /// Ids waiting for a transfer slot, in the order they will start.
  List<String> get queuedDownloadIds => transfers.queuedIds;
  int get queuedDownloadCount => transfers.queuedCount;
  bool isQueuedDownload(String trackId) => transfers.isQueued(trackId);

  /// Moves a waiting transfer to the front of its priority class. A transfer
  /// that is already running is left alone: interrupting it is a cancel.
  bool promoteDownload(String trackId) {
    final moved = transfers.promote(trackId);
    if (moved) notifyListeners();
    return moved;
  }

  /// Attempts left for [trackId] before the app stops retrying it.
  int retryRemaining(String trackId) => retryBudget.remaining(trackId);

  /// True when a download or retry for [trackId] may still be started.
  bool canStartTransfer(String trackId) =>
      !isActiveTransfer(trackId) && retryBudget.canRetry(trackId);

  /// True while [trackId] is queued or in flight.
  bool isActiveTransfer(String trackId) =>
      transfers.isActive(trackId) || _activeDownloads.containsKey(trackId);

  /// Cancels an active download by [trackId], if running.
  void cancelDownload(String trackId) {
    // A transfer that has not started yet is dropped from the queue instead.
    transfers.cancelQueued(trackId);
    retryBudget.clear(trackId);
    final token = _cancelTokens.remove(trackId);
    if (token != null && !token.isCancelled) {
      token.cancel('Download cancelled by user');
    }
    _notifyCancel(trackId);
    if (_activeDownloads.remove(trackId) != null) {
      notifyListeners();
    }
  }

  /// Cancels all active downloads immediately.
  void cancelAllDownloads() {
    final tokens = Map<String, CancelToken>.from(_cancelTokens);
    _cancelTokens.clear();
    for (final id in tokens.keys) {
      _notifyCancel(id);
    }
    for (final token in tokens.values) {
      if (!token.isCancelled) {
        token.cancel('All downloads stopped by user');
      }
    }
    if (_activeDownloads.isNotEmpty) {
      _activeDownloads.clear();
      notifyListeners();
    }
  }

  DownloadManagerService({required SettingsService settingsService})
      : _settingsService = settingsService;

  // Set after construction; lets a download reuse a file from the stream cache.
  StreamCacheService? _streamCache;
  void attachStreamCache(StreamCacheService cache) => _streamCache = cache;

  /// Sanitize filename for safe filesystem storage
  String _sanitizeFilename(String filename) {
    return filename
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Check if track is downloaded
  bool isDownloaded(String trackId) {
    return _settingsService.isDownloaded(trackId);
  }

  /// Check if track is currently downloading
  bool isDownloading(String trackId) {
    return _activeDownloads.containsKey(trackId);
  }

  /// Get download progress (0-100)
  double? getProgress(String trackId) {
    return _activeDownloads[trackId];
  }

  /// Get local file path for track
  String? getLocalPath(String trackId) {
    return _settingsService.getLocalPath(trackId);
  }

  /// Cleanup temporary playback files on startup
  Future<void> cleanupTemporaryFiles() async {
    if (kIsWeb) return;
    try {
      final downloadPath = await _settingsService.resolveWritableDownloadLocation();
      await PlatformHelper.cleanupTempFiles(downloadPath);
    } catch (e) {
      print('[DownloadManager] Cleanup error: $e');
    }
  }

  /// Download a track
  Future<bool> downloadTrack({
    required Track track,
    bool individual = true,
    required String streamUrl,
    Map<String, String>? streamHeaders,
    void Function(double progress)? onProgress,
    void Function(bool success, String? error)? onComplete,
    TransferPriority priority = TransferPriority.foreground,
  }) async {
    final trackId = track.id;
    // A bulk action over a partly downloaded playlist must not fetch a track
    // that is already on disk: it is the same file, so this is a no-op that
    // still records the individual owner when that is what was asked for.
    if (!kIsWeb && _settingsService.isDownloaded(trackId)) {
      if (individual) await _settingsService.markIndividualDownload(trackId);
      onComplete?.call(true, null);
      return true;
    }
    // The caller that actually ran the transfer owns onComplete. A second
    // caller asking for the same track waits on the same transfer and gets its
    // own callback once, so no progress dialog is left spinning.
    var ranHere = false;
    final bool saved;
    try {
      saved = await transfers.run<bool>(
        id: trackId,
        priority: priority,
        task: () {
          ranHere = true;
          retryBudget.started(trackId);
          return _transferTrack(
            track: track,
            streamUrl: streamUrl,
            streamHeaders: streamHeaders,
            onProgress: onProgress,
            onComplete: onComplete,
          );
        },
      );
    } on StateError {
      // Cancelled while it was still waiting for a slot.
      if (!ranHere) onComplete?.call(false, 'Download cancelled');
      return false;
    }
    if (saved) {
      retryBudget.succeeded(trackId);
    } else if (!ranHere) {
      onComplete?.call(false, _lastErrors[trackId]);
    }
    if (saved && individual && !kIsWeb) {
      await _settingsService.markIndividualDownload(track.id);
    }
    if (transfers.queuedCount == 0 && _activeDownloads.isEmpty) notifyListeners();
    return saved;
  }

  Future<bool> _transferTrack({
    required Track track,
    required String streamUrl,
    Map<String, String>? streamHeaders,
    void Function(double progress)? onProgress,
    void Function(bool success, String? error)? onComplete,
  }) async {
    final trackId = track.id;
    final title = track.title;
    final artist = track.artist;
    if (_activeDownloads.containsKey(trackId)) {
      debugPrint('[Download] Track $trackId already downloading');
      return false;
    }
    _lastErrors.remove(trackId);
    _lastHttpStatuses.remove(trackId);
    _lastFailureStages.remove(trackId);
    if (streamUrl.trim().isEmpty) {
      const msg = 'Empty stream URL returned by provider';
      _lastErrors[trackId] = msg;
      _lastFailureStages[trackId] = DownloadFailureStage.source;
      debugPrint('[Download] Error ($title): $msg');
      onComplete?.call(false, msg);
      return false;
    }

    final safeName = _sanitizeFilename('$artist - $title');
    // Preserve the stream's declared client identification for ordinary HTTP
    // media requests. Do not forward credentials/cookies supplied by an add-on.
    var userAgent = 'BeatBoss/1.0 (Flutter)';
    for (final entry in streamHeaders?.entries ??
        const Iterable<MapEntry<String, String>>.empty()) {
      final value = entry.value.trim();
      if (entry.key.toLowerCase() == 'user-agent' &&
          value.isNotEmpty &&
          !value.contains(RegExp(r'[\r\n]'))) {
        userAgent = value;
        break;
      }
    }

    // 1. DASH DETECTION (High Priority)
    final bool isDash = streamUrl.startsWith('data:application/dash+xml') || 
                        streamUrl.contains('.mpd') || 
                        (track.addonId?.contains('dash') ?? false); // Hint from provider logic if applicable

    if (isDash) {
        print('[Download] DASH manifest detected. Using segmented downloader.');
        final String downloadDir;
      try {
        downloadDir =
            kIsWeb ? '' : await _settingsService.resolveWritableDownloadLocation();
        if (!kIsWeb) await PlatformHelper.ensureDir(downloadDir);
      } catch (error) {
        _recordFailure(trackId, error, DownloadFailureStage.storage);
        onComplete?.call(false, 'Download storage unavailable');
        return false;
      }
      final saved = await _downloadDashTrack(
        track: track,
        manifestDataUri: streamUrl,
        downloadDir: downloadDir,
        safeName: safeName,
        onProgress: onProgress,
        onComplete: onComplete,
      );
      if (!saved) {
        _lastFailureStages.putIfAbsent(
            trackId, () => DownloadFailureStage.transfer);
      }
      return saved;
    }

    // ── WEB: standard direct download ──────────────────────────────────────
    if (kIsWeb) {
      _activeDownloads[trackId] = 0;
      notifyListeners();
      try {
        final success = await _dm.triggerWebDownload(streamUrl, '$safeName.m4a', track: track);
        _activeDownloads.remove(trackId);
        notifyListeners();
        onComplete?.call(success, success ? null : 'Browser download failed');
        return success;
      } catch (e) {
        _activeDownloads.remove(trackId);
        notifyListeners();
        onComplete?.call(false, e.toString());
        return false;
      }
    }

    // ── NATIVE: a cached copy is moved into the downloads folder instead ────
    final cache = _streamCache;
    if (cache != null) {
      try {
        final downloadDir = await _settingsService.resolveWritableDownloadLocation();
        final promoted = await cache.promote(track,
            destDir: downloadDir, safeName: safeName);
        if (promoted != null) {
          print('[Download] Reused cached file: $promoted');
          try {
            await _writeMetadata(promoted, track);
          } catch (e) {
            print('[Download] Metadata error (ignored): $e');
          }
          await _settingsService.registerDownload(trackId, promoted,
              track: track);
          _notifyComplete(trackId, title,
              success: true, message: 'Downloaded · $artist');
          notifyListeners();
          onComplete?.call(true, null);
          return true;
        }
      } catch (e) {
        print('[Download] Cache reuse failed, downloading instead: $e');
      }
    }

    // ── NATIVE: standard file download ──────────────────────────────────────
    var failureStage = DownloadFailureStage.storage;
    _activeDownloads[trackId] = 0;
    _notifyProgress(trackId, title, artist, 0);
    notifyListeners();

    try {
      await _nativeRequestPermissions();
      final downloadDir = await _settingsService.resolveWritableDownloadLocation();
      await PlatformHelper.ensureDir(downloadDir);

      final tempPath = '$downloadDir${PlatformHelper.pathSeparator}$safeName.tmp';

      print('[Download] Starting: $tempPath');

      final cancelToken = CancelToken();
      _cancelTokens[trackId] = cancelToken;

      failureStage = DownloadFailureStage.transfer;
      final contentType = await _dm.downloadNativeFileWithResume(
        dio: _dio,
        url: streamUrl,
        userAgent: userAgent,
        tempPath: tempPath,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (total > 0) {
            final progress = (received / total) * 100;
            _activeDownloads[trackId] = progress;
            _notifyProgress(trackId, title, artist, progress.round());
            onProgress?.call(progress);
            notifyListeners();
          }
        },
      );

      // A missing temp file means the transfer produced nothing. Reporting it
      // as a storage failure sent a real transfer problem down the wrong path
      // and told the user their download folder was unwritable.
      if (!PlatformHelper.fileExists(tempPath)) {
        _lastFailureStages[trackId] = DownloadFailureStage.transfer;
        throw Exception('Download failed - file not found');
      }

      failureStage = DownloadFailureStage.storage;
      // 2. Detect Format & Rename

      // Determine extension from Content-Type
      String extension = _detectExtension(contentType);

      print('[Download] Detected format: $extension (ContentType: $contentType)');

      final finalPath = '$downloadDir${PlatformHelper.pathSeparator}$safeName$extension';

      // Rename .tmp -> .extension
      await PlatformHelper.renameFile(tempPath, finalPath);

      // Write Metadata (Try-Catch Wrapper)
      print('[Download] Writing metadata to $finalPath...');
      await Future.delayed(const Duration(milliseconds: 500)); // Wait for file handle release
      
      await _writeMetadata(finalPath, track);

      if (!PlatformHelper.fileExists(finalPath) ||
          PlatformHelper.fileSize(finalPath) == 0) {
        throw StateError('Saved media file is missing or empty');
      }
      failureStage = DownloadFailureStage.library;
      // Register download in settings (with metadata)
      await _settingsService.registerDownload(trackId, finalPath, track: track);

      _cancelTokens.remove(trackId);
      _activeDownloads.remove(trackId);
      _notifyComplete(trackId, title,
          success: true, message: 'Downloaded · $artist');
      notifyListeners();

      print('[Download] Complete: $finalPath');
      onComplete?.call(true, null);
      return true;
    } catch (e, st) {
      final isCancelled = e is DioException && CancelToken.isCancel(e);
      final errText = isCancelled
          ? 'Download cancelled'
          : (e is DioException
              ? '${e.type.name}${e.response?.statusCode != null ? ' (HTTP ${e.response!.statusCode})' : ''}: ${e.message ?? e.error ?? e}'
              : e.toString());
      if (!isCancelled) {
        _lastErrors[trackId] = errText;
        _recordFailure(
          trackId,
          e,
          PlatformHelper.isDiskError(e)
              ? DownloadFailureStage.storage
              : failureStage,
        );
      }
      debugPrint('[Download] FAILED "$title" ($trackId): $errText\n$st');
      _cancelTokens.remove(trackId);
      _activeDownloads.remove(trackId);
      if (isCancelled) {
        _notifyCancel(trackId);
      } else {
        _notifyComplete(trackId, title, success: false, message: errText);
      }
      notifyListeners();
      onComplete?.call(false, errText);
      return false;
    }
  }

  /// Helper to detect extension from Content-Type
  String _detectExtension(String? contentType) {
    if (contentType == null) return '.m4a'; // Default

    if (contentType.contains('audio/flac') ||
        contentType.contains('application/x-flac')) {
      return '.flac';
    }
    if (contentType.contains('audio/mp4') ||
        contentType.contains('audio/x-m4a')) {
      return '.m4a';
    }
    if (contentType.contains('audio/mpeg')) {
      return '.mp3';
    }
    if (contentType.contains('audio/ogg') ||
        contentType.contains('application/ogg') ||
        contentType.contains('video/ogg')) {
      return '.ogg';
    }
    if (contentType.contains('audio/opus') ||
        contentType.contains('audio/webm')) {
      // Common for YouTube streams
      return '.opus';
    }

    return '.m4a'; // Default fallback
  }

  Future<void> _nativeRequestPermissions() async {
    if (kIsWeb) return;
    // Permission requests are native-only (permission_handler)
    // We call them via the native helper to avoid dart:html/dart:io conflicts
    await _dm.requestNativePermissions(
      isAndroid: PlatformHelper.isAndroid,
      isIOS: PlatformHelper.isIOS,
    );
  }

  Future<void> _writeMetadata(String filePath, Track track) async {
    if (kIsWeb) return;
    // Delegated to native-only helper (audiotags/FlacUtils)
    await _dm.writeNativeMetadata(filePath, track, _dio);
  }

  Future<bool> _downloadDashTrack({
    required Track track,
    required String manifestDataUri,
    required String downloadDir,
    required String safeName,
    void Function(double progress)? onProgress,
    void Function(bool success, String? error)? onComplete,
  }) async {
    if (kIsWeb) {
      return _dm.downloadDashTrack(
        track: track,
        manifestDataUri: manifestDataUri,
        downloadDir: downloadDir,
        safeName: safeName,
        settingsService: _settingsService,
        dio: _dio,
        activeDownloads: _activeDownloads,
        notifyCallback: notifyListeners,
        onProgress: onProgress,
        onComplete: onComplete,
      );
    }
    if (!kIsWeb) {
      _notifyProgress(track.id, track.title, track.artist, 0);
    }
    return _dm.downloadDashTrack(
      track: track,
      manifestDataUri: manifestDataUri,
      downloadDir: downloadDir,
      safeName: safeName,
      settingsService: _settingsService,
      dio: _dio,
      activeDownloads: _activeDownloads,
      notifyCallback: notifyListeners,
      onProgress: (p) {
        _notifyProgress(track.id, track.title, track.artist, p.round());
        onProgress?.call(p);
      },
      onComplete: (ok, err) {
        _notifyComplete(
          track.id,
          track.title,
          success: ok,
          message: ok ? 'Downloaded · ${track.artist}' : err,
        );
        onComplete?.call(ok, err);
      },
    );
  }

  Future<bool> removeOfflineEntry(String trackId, {String? collectionId}) async {
    if (kIsWeb) return false;
    if (await _settingsService.detachSharedDownload(trackId,
        collectionId: collectionId)) {
      notifyListeners();
      return true;
    }
    return deleteDownload(trackId);
  }

  /// Delete a downloaded track
  Future<bool> deleteDownload(String trackId) async {
    if (kIsWeb) return false;
    // Never delete an attached local library file with the same track ID.
    final path = _settingsService.getDownloadedTracks()[trackId];
    if (path == null) return false;
    try {
      final sharedPath = _settingsService.getDownloadedTracks().entries.any(
          (e) => e.key != trackId && e.value == path);
      if (!sharedPath) PlatformHelper.deleteFile(path);
      await _settingsService.unregisterDownload(trackId);
      notifyListeners();
      return true;
    } catch (e) {
      print('[Download] Delete error: $e');
      return false;
    }
  }
}
