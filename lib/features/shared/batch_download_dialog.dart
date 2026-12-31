import 'package:flutter/material.dart';
import 'beatboss_motion.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/models/downloaded_playlist.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/services/transfer_scheduler.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/platform_helper.dart';
import 'track_menu.dart';

class BatchDownloadDialog extends StatefulWidget {
  final List<Track> tracks;

  final DownloadedPlaylist? playlist;
  // A repair must never overwrite a collection edited during the transfer.
  final bool retryExisting;
  final int unavailableCount;
  const BatchDownloadDialog({
    super.key,
    required this.tracks,
    this.playlist,
    this.retryExisting = false,
    this.unavailableCount = 0,
  }) : assert(!retryExisting || playlist != null);

  @override
  State<BatchDownloadDialog> createState() => _BatchDownloadDialogState();
}

class _BatchDownloadDialogState extends State<BatchDownloadDialog> {
  bool _calculating = true;
  List<Track> _toDownload = [];
  int _alreadyDownloadedCount = 0;

  // Progress
  bool _started = false;
  int _completed = 0;
  int _failed = 0;
  int _total = 0;
  String? _statusMessage;
  bool _stopRequested = false;
  bool _finished = false;
  bool _groupSaved = false;
  final Set<int> _httpFailureStatuses = {};
  final Set<DownloadFailureStage> _failureStages = {};

  final _inFlight = <String>{};
  bool _repair = false;

  // Concurrency
  final int _batchSize = 5;

  @override
  void initState() {
    super.initState();
    _repair = widget.retryExisting;
    _calculateDownloads();
  }

  Future<void> _calculateDownloads() async {
    final settings = context.read<SettingsService>();
    final available = settings
        .getAvailableDownloadedTracks()
        .map((track) => track.id)
        .toSet();
    final List<Track> pending = [];
    int exists = 0;

    final seen = <String>{};
    for (final track in widget.tracks) {
      if (!seen.add(track.id)) continue;
      if (available.contains(track.id)) {
        exists++;
      } else {
        pending.add(track);
      }
    }

    final grouped = pending.isEmpty && await _savePlaylist(settings);
    if (mounted) {
      setState(() {
        _groupSaved = grouped;
        _toDownload = pending;
        _alreadyDownloadedCount = exists;
        _calculating = false;
        _total = pending.length;
      });
    }
  }

  Future<bool> _savePlaylist(SettingsService settings) async {
    final playlist = widget.playlist;
    if (playlist == null || _repair) return false;
    try {
      return await settings.saveDownloadedPlaylist(playlist);
    } catch (_) {
      // A failed group save does not undo completed audio downloads.
      return false;
    }
  }

  void _retryFailed() {
    setState(() {
      _repair = true;
      _started = false;
      _finished = false;
      _completed = 0;
      _failed = 0;
      _calculating = true;
      _failureStages.clear();
      _httpFailureStatuses.clear();
    });
    _calculateDownloads();
  }

  void _startDownload() async {
    final settings = context.read<SettingsService>();
    final s = AppStrings.forCode(settings.localeCode);
    setState(() {
      _started = true;
      _statusMessage = s.startingBatchDownload;
    });

    final dlService = context.read<DownloadManagerService>();
    final addonService = context.read<AddonService>();

    // Transfers use artist/title filenames. Refuse to replace a different
    // track's registered file when two recordings share a display name.
    final claimedNames = <String>{};
    String fileStem(Track track) => '${track.artist} - ${track.title}'
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();

    bool eligible(Track track) {
      if (!_repair) return true;
      final paths = settings.getDownloadedTracks();
      final path = paths[track.id];
      if (path != null && PlatformHelper.fileExists(path)) return false;
      final stem = fileStem(track);
      if (claimedNames.contains(stem)) return false;
      for (final entry in paths.entries) {
        if (entry.key == track.id) continue;
        final name = entry.value.split(PlatformHelper.pathSeparator).last;
        final dot = name.lastIndexOf('.');
        if (dot > 0 && name.substring(0, dot).toLowerCase() == stem) return false;
      }
      return !dlService.isDownloading(track.id) &&
          settings.getDownloadedPlaylists().any((group) =>
              group.id == widget.playlist!.id &&
              group.trackIds.contains(track.id));
    }

    // Process in batches
    for (int i = 0; i < _toDownload.length; i += _batchSize) {
      if (!mounted) {
        break;
      }

      final end = (i + _batchSize < _toDownload.length)
          ? i + _batchSize
          : _toDownload.length;
      final batch = _toDownload.sublist(i, end);

      setState(() {
        _statusMessage = s.downloadingRange(i + 1, end, _total);
      });

      if (_stopRequested) break;

      // Execute batch concurrently
      await Future.wait(batch.map((track) async {
        try {
          if (!eligible(track)) {
            if (mounted) setState(() => _failed++);
            return;
          }
          // Fetch stream URL from the corresponding addon
          final streamResult = await addonService.getStreamResult(
            track.addonTrackId ?? track.id,
            addonId: track.addonId,
            isrc: track.isrc,
            title: track.title,
            artist: track.artist,
          );
          final streamUrl = streamResult?.url;

          if (_stopRequested || !mounted) return;
          if (streamUrl != null && streamUrl.trim().isNotEmpty) {
            final resolved = streamResult!.enrichTrack(track);
            if ((_repair && resolved.id != track.id) ||
                !eligible(resolved) ||
                dlService.isDownloading(track.id)) {
              setState(() => _failed++);
              return;
            }
            if (_repair) claimedNames.add(fileStem(resolved));
            _inFlight.add(track.id);
            final bool saved;
            try {
              saved = await dlService.downloadTrack(
                individual: widget.playlist == null,
                track: resolved,
                streamUrl: streamUrl,
                streamHeaders: streamResult.headers,
                // A collection the user started queues behind a track they
                // asked for on its own.
                priority: TransferPriority.batch,
              );
            } finally {
              _inFlight.remove(track.id);
            }
            if (mounted) {
              setState(() {
                if (saved) {
                  _completed++;
                } else {
                  _failed++;
                  final status = dlService.getHttpFailureStatus(track.id);
                  if (status != null) _httpFailureStatuses.add(status);
                  final stage = dlService.getFailureStage(track.id);
                  if (stage != null) _failureStages.add(stage);
                }
              });
            }
          } else {
            if (mounted) {
              setState(() {
                _failed++;
                _failureStages.add(DownloadFailureStage.source);
              });
            }
          }
        } catch (e) {
          print('Error downloading ${track.title}: $e');
          if (mounted) setState(() => _failed++);
        }
      }));
    }

    // Keep the tracks that finished even if the rest of the batch was stopped.
    final grouped = await _savePlaylist(settings);
    if (mounted && !_stopRequested) {
      setState(() {
        _groupSaved = grouped;
        _finished = true;
        _statusMessage = s.batchFinished(_completed, _failed);
      });
    }
  }

  // Flag to control the loop

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    // Prevent back button unless finished or stopped
    // If _stopRequested is true, we allow popping.
    // If !_started is true (initial state), we allow popping.
    // If completed+failed == total, we allow popping.
    final canPop = !_started || _stopRequested || _finished;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.stopDownloadsBeforeClosing)),
        );
      },
      child: AlertDialog(
        scrollable: true,
        title: Text(_repair
            ? (s.code == 'ar' ? 'إعادة محاولة التنزيل' : 'Retry missing downloads')
            : s.downloadAll),
        content: _calculating
            ? const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              )
            : !_started && !_stopRequested
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.foundNSongs(widget.tracks.length)),
                      if (widget.unavailableCount > 0)
                        Text(s.code == 'ar'
                            ? '${widget.unavailableCount} قيد التنزيل أو تحتاج إلى المجموعة الأصلية'
                            : '${widget.unavailableCount} already in progress or need the original collection'),
                      if (_alreadyDownloadedCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                              s.alreadyDownloadedSkipped(
                                  _alreadyDownloadedCount),
                              style: const TextStyle(color: Colors.orange)),
                        ),
                      const SizedBox(height: 15),
                      Text(
                        _toDownload.isNotEmpty
                            ? s.readyToDownloadN(_toDownload.length)
                            : s.allSongsDownloaded,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (_groupSaved)
                        const Text('Playlist saved in Downloads',
                            textAlign: TextAlign.center),
                      if (_toDownload.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            s.stayOnScreenHint,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DownloadCompletionMotion(
                        progress:
                            _total > 0 ? (_completed + _failed) / _total : 0,
                        finished: _finished && !_stopRequested,
                        failed: _finished && _failed > 0,
                        label: _stopRequested
                            ? s.downloadStopped
                            : (_statusMessage ?? ''),
                      ),
                      const SizedBox(height: 5),
                      Text(s.completedOfTotal(_completed, _total)),
                      if (!_finished && _failed > 0)
                        Text(s.nFailed(_failed),
                            style: const TextStyle(color: Colors.red)),
                      if (_finished)
                        for (final stage in _failureStages)
                          Text(downloadFailureMessage(s, stage),
                              textAlign: TextAlign.center),
                      if (_groupSaved)
                        const Text('Playlist saved in Downloads',
                            textAlign: TextAlign.center),
                      if (_finished && _httpFailureStatuses.isNotEmpty)
                        Text(_httpFailureStatuses
                            .take(3)
                            .map((status) => 'HTTP $status')
                            .join(' · ')),
                    ],
                  ),
        actions: [
          if (!_started && !_stopRequested) ...[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_groupSaved ? s.closeLabel : s.cancel),
            ),
            if (_toDownload.isNotEmpty)
              ElevatedButton(
                onPressed: _startDownload,
                child: Text(s.downloadNSongs(_toDownload.length)),
              ),
          ] else if (_stopRequested || _finished) ...[
            if (_finished && _failed > 0 && (_groupSaved || _repair))
              TextButton.icon(
                onPressed: _retryFailed,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(s.code == 'ar' ? 'إعادة المحاولة' : 'Retry'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.closeLabel),
            ),
          ] else ...[
            // Running state
            TextButton(
              onPressed: () {
                final downloads = context.read<DownloadManagerService>();
                for (final id in _inFlight.toList()) {
                  downloads.cancelDownload(id);
                }
                setState(() => _stopRequested = true);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(s.stopNow),
            ),
          ],
        ],
      ),
    );
  }
}
