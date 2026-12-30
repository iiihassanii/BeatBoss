import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/platform_helper.dart';

/// Includes attached local folders as well as permanent downloads. Temporary
/// streaming cache is not a reliable offline source.
class PlaylistAvailability {
  final _exists = <String, bool>{};

  void clear() => _exists.clear();

  bool contains(SettingsService settings, Track track) {
    if (kIsWeb) return false;
    final path = settings.getLocalPath(track.id);
    if (path == null || path.isEmpty) return false;
    return _exists.putIfAbsent(path, () => PlatformHelper.fileExists(path));
  }
}

class PlaylistStatsActions extends StatelessWidget {
  const PlaylistStatsActions({
    super.key,
    required this.title,
    required this.tracks,
    required this.settings,
    required this.onOffline,
  });

  final String title;
  final List<Track> tracks;
  final SettingsService settings;
  final VoidCallback onOffline;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Wrap(
      spacing: 8,
      children: [
        TextButton.icon(
          icon: const Icon(Icons.bar_chart_rounded),
          label: Text(rtl ? 'إحصائيات القائمة' : 'Playlist stats'),
          onPressed: () => _showStats(context, rtl),
        ),
        if (!kIsWeb)
          TextButton.icon(
            icon: const Icon(Icons.offline_pin_outlined),
            label: Text(rtl ? 'المتاحة دون إنترنت فقط' : 'Offline only'),
            onPressed: onOffline,
          ),
      ],
    );
  }

  void _showStats(BuildContext context, bool rtl) {
    final available = PlaylistAvailability();
    final artists = <String>{};
    final albums = <String>{};
    final ids = <String>{};
    var offline = 0;
    var seconds = 0;
    var timed = 0;
    for (final track in tracks) {
      final artist = track.artist.trim().toLowerCase();
      final album = track.albumTitle?.trim().toLowerCase() ?? '';
      if (artist.isNotEmpty && artist != 'unknown artist') artists.add(artist);
      if (album.isNotEmpty && album != 'unknown album') albums.add(album);
      if (track.id.isNotEmpty) ids.add(track.id);
      if (available.contains(settings, track)) offline++;
      final duration = track.duration ?? 0;
      if (duration > 0) {
        timed++;
        seconds += duration > 10000 ? duration ~/ 1000 : duration;
      }
    }

    String clock(int value) {
      final h = value ~/ 3600;
      final m = (value ~/ 60 % 60).toString().padLeft(2, '0');
      final s = (value % 60).toString().padLeft(2, '0');
      return h == 0 ? '$m:$s' : '$h:$m:$s';
    }

    final stats = <String, String>{
      rtl ? 'عدد الأغاني' : 'Tracks': '${tracks.length}',
      rtl ? 'أغانٍ فريدة' : 'Unique tracks': '${ids.length}',
      rtl ? 'الفنانون' : 'Artist credits': '${artists.length}',
      rtl ? 'عناوين الألبومات' : 'Album titles': '${albums.length}',
      if (timed > 0) ...{
        rtl ? 'مجموع المدد المعروفة' : 'Known duration': clock(seconds),
        rtl ? 'متوسط مدة الأغنية' : 'Average length': clock(seconds ~/ timed),
      },
      if (!kIsWeb)
        rtl ? 'متاحة دون إنترنت' : 'Available offline': '$offline / ${tracks.length}',
    };

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final entry in stats.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Expanded(child: Text(entry.key)),
                    const SizedBox(width: 8),
                    Flexible(
                      fit: FlexFit.tight,
                      child: Text(entry.value,
                          textAlign: rtl ? TextAlign.left : TextAlign.right,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(sheet).textTheme.titleMedium),
                    ),
                  ]),
                ),
              if (!kIsWeb)
                LinearProgressIndicator(
                  value: tracks.isEmpty ? 0 : offline / tracks.length,
                  semanticsLabel: rtl ? 'متاحة دون إنترنت' : 'Available offline',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
