import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/local_library_service.dart';
import '../../core/services/settings_service.dart';
import '../player/player_bar.dart';
import '../shared/track_list_tile.dart';

typedef _Identity = (String?, String);

enum _Rule {
  liked('Liked', 'المفضلة'),
  offline('Downloaded', 'المنزلة'),
  shared('In multiple playlists', 'في أكثر من قائمة'),
  unfiled('Outside playlists', 'خارج القوائم'),
  short('Under 3 min', 'أقل من ٣ دقائق'),
  long('Over 6 min', 'أكثر من ٦ دقائق');

  const _Rule(this.en, this.ar);
  final String en, ar;
}

/// Local, derived views. Rebuild membership on data changes without copying
/// media or changing the order or content of a source playlist.
class SmartPlaylistsPage extends StatelessWidget {
  const SmartPlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LocalLibraryService>();
    final settings = context.watch<SettingsService>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final tracks = <_Identity, Track>{};
    final liked = <_Identity>{};
    final offline = <_Identity>{};
    final membership = <_Identity, Set<String>>{};

    void collect(Iterable<Track> source, {Set<_Identity>? tags, String? listId}) {
      for (final track in source) {
        if (track.id.trim().isEmpty || track.isPodcast) continue;
        final key = (track.addonId, track.id);
        tracks.putIfAbsent(key, () => track);
        tags?.add(key);
        if (listId != null) {
          (membership[key] ??= <String>{}).add(listId);
        }
      }
    }

    if (!kIsWeb) collect(settings.getAvailableDownloadedTracks(), tags: offline);
    collect(library.getFavourites(), tags: liked);
    for (final list in library.getLibraries()) {
      collect(library.getLibraryTracks(list.id), listId: list.id);
    }
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'قوائم التشغيل الذكية' : 'Smart playlists')),
      bottomNavigationBar: const PlayerBar(avoidBottomInset: true),
      body: SafeArea(child: _RulesView(
        tracks: tracks, liked: liked, offline: offline, membership: membership,
      )),
    );
  }
}

class _RulesView extends StatefulWidget {
  const _RulesView({required this.tracks, required this.liked,
    required this.offline, required this.membership});

  final Map<_Identity, Track> tracks;
  final Set<_Identity> liked, offline;
  final Map<_Identity, Set<String>> membership;

  @override
  State<_RulesView> createState() => _RulesViewState();
}

class _RulesViewState extends State<_RulesView> {
  final _rules = <_Rule>{_Rule.liked};

  void _toggle(_Rule rule, bool enabled) {
    setState(() {
      if (!enabled) {
        _rules.remove(rule);
        return;
      }
      if (rule == _Rule.shared) _rules.remove(_Rule.unfiled);
      if (rule == _Rule.unfiled) _rules.remove(_Rule.shared);
      if (rule == _Rule.short) _rules.remove(_Rule.long);
      if (rule == _Rule.long) _rules.remove(_Rule.short);
      _rules.add(rule);
    });
  }

  bool _matches(MapEntry<_Identity, Track> entry) {
    final key = entry.key;
    final duration = entry.value.duration ?? 0;
    final seconds = duration > 10000 ? duration ~/ 1000 : duration;
    return _rules.every((rule) => switch (rule) {
      _Rule.liked => widget.liked.contains(key),
      _Rule.offline => widget.offline.contains(key),
      _Rule.shared => (widget.membership[key]?.length ?? 0) > 1,
      _Rule.unfiled => !widget.membership.containsKey(key),
      _Rule.short => seconds > 0 && seconds < 180,
      _Rule.long => seconds > 360,
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final player = context.read<AudioPlayerService>();
    final songs = widget.tracks.entries.where(_matches)
        .map((entry) => entry.value).toList(growable: false);
    return ListView.builder(
      key: ValueKey(_rules.map((r) => r.name).join(',')),
      padding: const EdgeInsets.only(bottom: 20),
      itemCount: songs.length + 1,
      itemBuilder: (context, index) {
        if (index != 0) {
          final row = index - 1;
          return TrackListTile(
            track: songs[row], tracks: songs, index: row,
            onPlay: () => player.playAll(songs, startIndex: row),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ar
                ? 'تتحدث النتائج مع مكتبتك. اختر شرطاً أو أكثر لتطبيقها معاً خلال هذه الجلسة.'
                : 'Updates with your library. Combine rules for this session. Songs must match every selected rule.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final rule in _Rule.values)
                if (!kIsWeb || rule != _Rule.offline)
                  FilterChip(
                    label: Text(ar ? rule.ar : rule.en),
                    selected: _rules.contains(rule),
                    onSelected: (on) => _toggle(rule, on),
                  ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Semantics(liveRegion: true,
                child: Text(AppStrings.of(context).nSongs(songs.length))),
              if (songs.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(ar ? 'تشغيل الكل' : 'Play all'),
                  onPressed: () => player.playAll(songs, startIndex: 0),
                ),
              if (_rules.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_rules.clear),
                  child: Text(ar ? 'إزالة الشروط' : 'Clear rules'),
                ),
            ]),
            if (songs.isEmpty)
              Text(widget.tracks.isEmpty
                  ? (ar ? 'أضف أغاني إلى المفضلة أو قوائمك أولاً.'
                      : 'Add songs to your favourites or playlists first.')
                  : (ar ? 'لا توجد أغانٍ مطابقة. جرّب شروطاً أخرى.'
                      : 'No matching songs. Try another combination.')),
          ]),
        );
      },
    );
  }
}
