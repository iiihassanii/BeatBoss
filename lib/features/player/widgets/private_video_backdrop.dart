import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../../core/models/models.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/utils/platform_helper.dart';
import '../animated_artwork.dart';

const _storage = MethodChannel('com.beatboss.app/private_video');

/// Manages manually selected files only. No networking, exports or backups.
class PrivateVideoLibrary extends ChangeNotifier {
  PrivateVideoLibrary({Future<String?> Function()? directory})
      : _directoryPath = directory ?? _iosDirectory;

  static final instance = PrivateVideoLibrary();
  static const maxVideoBytes = 250 * 1024 * 1024;
  static final _safeFile = RegExp(r'^clip-[0-9]+\.(mp4|mov|m4v)$');
  static const _extensions = {'mp4', 'mov', 'm4v'};
  final Future<String?> Function() _directoryPath;
  final _paths = <String, Future<String?>>{};
  final _busy = <String>{};

  static Future<String?> _iosDirectory() =>
      _storage.invokeMethod<String>('directory');

  static String trackKey(Track track) => sha256
      .convert(utf8
          .encode(jsonEncode([track.addonId, track.addonTrackId ?? track.id])))
      .toString();

  Future<Directory> _folder(String key) async {
    final path = await _directoryPath();
    if (path == null)
      throw const PrivateVideoException('Video storage is unavailable.');
    return Directory('$path/$key');
  }

  Future<File?> _readFile(Directory dir) async {
    final marker = File('${dir.path}/active');
    if (!await marker.exists() || await marker.length() > 80) return null;
    final file = (await marker.readAsString()).trim();
    if (!_safeFile.hasMatch(file)) return null;
    final media = File('${dir.path}/$file');
    return await media.exists() ? media : null;
  }

  Future<String?> pathFor(Track track) {
    final key = trackKey(track);
    final cached = _paths.remove(key);
    final future = cached ?? _lookup(key);
    _paths[key] = future;
    if (_paths.length > 128) _paths.remove(_paths.keys.first);
    return future;
  }

  Future<String?> _lookup(String key) async {
    try {
      return (await _readFile(await _folder(key)))?.path;
    } catch (_) {
      return null;
    }
  }

  /// Copies the file locally, validates it, then atomically replaces the
  /// association. A failed import leaves the old clip untouched.
  Future<void> replace(
    Track track,
    XFile source, {
    required Future<void> Function(File file) validate,
  }) async {
    final key = trackKey(track);
    if (!_busy.add(key))
      throw const PrivateVideoException(
          'A video is being saved for this song.');
    File? newMedia;
    File? nextMarker;
    var committed = false;
    try {
      final ext = source.name.split('.').last.toLowerCase();
      if (!_extensions.contains(ext)) {
        throw const PrivateVideoException('Choose an MP4, MOV or M4V video.');
      }
      final length = await source.length();
      if (length <= 0 || length > maxVideoBytes) {
        throw const PrivateVideoException('Choose a video under 250 MB.');
      }
      final dir = await _folder(key);
      await dir.create(recursive: true);
      final previous = await _readFile(dir);
      final name = 'clip-${DateTime.now().microsecondsSinceEpoch}.$ext';
      newMedia = File('${dir.path}/$name');
      final sink = newMedia.openWrite();
      try {
        var written = 0;
        await sink.addStream(source.openRead().map((chunk) {
          written += chunk.length;
          if (written > maxVideoBytes) {
            throw const PrivateVideoException('Choose a video under 250 MB.');
          }
          return chunk;
        }));
        if (written == 0)
          throw const PrivateVideoException('This file has no video data.');
      } finally {
        await sink.close();
      }
      await validate(newMedia);
      nextMarker = File('${dir.path}/next');
      await nextMarker.writeAsString(name, flush: true);
      await nextMarker.rename('${dir.path}/active');
      committed = true;
      _paths[key] = Future.value(newMedia.path);
      notifyListeners();
      if (previous != null && previous.path != newMedia.path)
        await _cleanup(previous);
    } finally {
      _busy.remove(key);
      if (!committed) {
        await _cleanup(newMedia);
        await _cleanup(nextMarker);
      }
    }
  }

  Future<void> remove(Track track) async {
    final key = trackKey(track);
    if (!_busy.add(key))
      throw const PrivateVideoException(
          'A video is being saved for this song.');
    try {
      final dir = await _folder(key);
      if (await dir.exists()) await dir.delete(recursive: true);
      _paths[key] = Future.value(null);
      notifyListeners();
    } finally {
      _busy.remove(key);
    }
  }

  static Future<void> _cleanup(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The active association is authoritative even if cleanup must wait.
    }
  }
}

class PrivateVideoException implements Exception {
  const PrivateVideoException(this.message);
  final String message;
}

Future<void> showPrivateVideoOptions(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _PrivateVideoOptions(track: track),
  );
}

class _PrivateVideoOptions extends StatefulWidget {
  const _PrivateVideoOptions({required this.track});
  final Track track;

  @override
  State<_PrivateVideoOptions> createState() => _PrivateVideoOptionsState();
}

class _PrivateVideoOptionsState extends State<_PrivateVideoOptions> {
  final library = PrivateVideoLibrary.instance;
  bool _busy = false;
  String? _message;

  Future<void> _change({required bool remove}) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (remove) {
        await library.remove(widget.track);
        if (mounted) setState(() => _message = 'Private backdrop removed.');
      } else {
        final source = await openFile(acceptedTypeGroups: const [
          XTypeGroup(label: 'Videos', uniformTypeIdentifiers: [
            'public.mpeg-4',
            'com.apple.quicktime-movie',
            'com.apple.m4v-video',
          ]),
        ]);
        if (source == null) return;
        try {
          if (!mounted) return;
          await library.replace(widget.track, source, validate: _validate);
        } finally {
          // file_selector opens iOS documents as copies. Only temporary
          // app-container copies are eligible for cleanup in native code.
          try {
            await _storage.invokeMethod<void>('discardPickerCopy', source.path);
          } catch (_) {}
        }
        if (mounted)
          setState(() => _message = 'Private backdrop saved on this iPhone.');
      }
    } on PrivateVideoException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _message = remove
            ? 'Could not remove this backdrop. Try again.'
            : 'Could not save this video. Check free storage and try another file.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _validate(File file) async {
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize().timeout(const Duration(seconds: 12));
      if (controller.value.size.isEmpty ||
          controller.value.duration == Duration.zero) {
        throw const PrivateVideoException(
            'This file cannot be played as a video. Try another MP4 or MOV.');
      }
    } catch (_) {
      throw const PrivateVideoException(
          'This file cannot be played as a video. Try another MP4 or MOV.');
    } finally {
      await controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListenableBuilder(
          listenable: library,
          builder: (context, _) => FutureBuilder<String?>(
            future: library.pathFor(widget.track),
            builder: (context, snapshot) {
              final existing = snapshot.data != null;
              final ready = snapshot.connectionState == ConnectionState.done;
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Private video backdrop',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text('${widget.track.title} • ${widget.track.artist}',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    const Text(
                        'Pick a file from Files. BeatBoss keeps a local copy and loops it silently behind Now Playing.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    if (_busy) const LinearProgressIndicator(),
                    if (_message case final message?)
                      Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(message, textAlign: TextAlign.center)),
                    ListTile(
                      leading: const Icon(Icons.video_file_outlined),
                      title: Text(existing ? 'Replace video' : 'Choose video'),
                      enabled: ready && !_busy,
                      onTap:
                          ready && !_busy ? () => _change(remove: false) : null,
                    ),
                    if (existing)
                      ListTile(
                        leading: const Icon(Icons.delete_outline_rounded),
                        title: const Text('Remove from this song'),
                        subtitle: const Text('Keeps your original file'),
                        enabled: !_busy,
                        onTap: !_busy ? () => _change(remove: true) : null,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

/// A silent, aspect-filled clip behind the theme's ordinary controls. Unmapped
/// tracks, invalid media, reduced-motion and disabled settings show normal art.
class PrivateVideoBackdrop extends StatelessWidget {
  const PrivateVideoBackdrop({
    super.key,
    required this.track,
    required this.playing,
    required this.isDark,
  });

  final Track track;
  final bool playing;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (!PlatformHelper.isIOS ||
        MediaQuery.disableAnimationsOf(context) ||
        !context
            .select<SettingsService, bool>((s) => s.privateVideoBackdrops)) {
      return const SizedBox.shrink();
    }
    final library = PrivateVideoLibrary.instance;
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) => FutureBuilder<String?>(
        key: ValueKey(PrivateVideoLibrary.trackKey(track)),
        future: library.pathFor(track),
        builder: (context, snapshot) {
          final path = snapshot.data;
          if (path == null) return const SizedBox.shrink();
          return _PrivateVideoClip(
            key: ValueKey(path),
            path: path,
            playing: playing && visible,
            isDark: isDark,
          );
        },
      ),
    );
  }
}

class _PrivateVideoClip extends StatefulWidget {
  const _PrivateVideoClip(
      {super.key,
      required this.path,
      required this.playing,
      required this.isDark});
  final String path;
  final bool playing;
  final bool isDark;

  @override
  State<_PrivateVideoClip> createState() => _PrivateVideoClipState();
}

class _PrivateVideoClipState extends State<_PrivateVideoClip> {
  late final _controller = VideoPlayerController.file(
    File(widget.path),
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _controller.initialize().timeout(const Duration(seconds: 12));
      if (!mounted) return;
      await _controller.setVolume(0);
      if (!mounted) return;
      await _controller.setLooping(true);
      if (!mounted) return;
      setState(() => _ready = true);
      await _syncPlayback();
    } catch (_) {
      // An unavailable clip must not interfere with normal music playback.
    }
  }

  Future<void> _syncPlayback() async {
    if (!_ready) return;
    try {
      if (widget.playing) {
        await _controller.play();
      } else {
        await _controller.pause();
      }
    } catch (_) {
      if (mounted) setState(() => _ready = false);
    }
  }

  @override
  void didUpdateWidget(_PrivateVideoClip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) unawaited(_syncPlayback());
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();
    final tint = widget.isDark ? Colors.black : Colors.white;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedArtworkSurface(controller: _controller),
          DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tint.withValues(alpha: 0.57),
              tint.withValues(alpha: widget.isDark ? 0.22 : 0.34),
              tint.withValues(alpha: 0.88),
            ],
            stops: const [0, 0.38, 1],
          ))),
        ],
      ),
    );
  }
}
