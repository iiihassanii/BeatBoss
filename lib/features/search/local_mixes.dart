import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/history_service.dart';
import '../../core/services/local_library_service.dart';
import '../../core/services/settings_service.dart';
import 'local_match.dart';

enum _Mix {
  daily('Daily Mix', 'مزيج اليوم'),
  weekly('Discover Weekly', 'اكتشافات الأسبوع'),
  artist('Artist Radio', 'راديو الفنان'),
  mood('Mood Mix', 'مزيج المزاج'),
  rediscover('Rediscover', 'إعادة اكتشاف'),
  gems('Hidden Gems', 'جواهر مخفية');

  const _Mix(this.en, this.ar);
  final String en;
  final String ar;
}

typedef _Selection = ({List<Track> songs, String description});

Map<_Mix, _Selection> _buildMixes(
  Iterable<Track> source,
  HistoryService history,
  DateTime now,
  bool ar,
) {
  final counts = history.localPlayCounts(now);
  (String, String) key(Track t) =>
      (t.title.trim().toLowerCase(), t.artist.trim().toLowerCase());

  final byName = <(String, String), Track?>{};
  for (final track in LocalMatch.merge(source)) {
    final id = key(track);
    if (track.isPodcast || track.id.trim().isEmpty || id.$1.isEmpty ||
        id.$2.isEmpty || id.$1 == 'unknown title' || id.$2 == 'unknown artist') {
      continue;
    }
    // Stats have no provider IDs. Omit ambiguous versions instead of
    // attaching play counts to an arbitrary recording.
    byName[id] = byName.containsKey(id) ? null : track;
  }
  final songs = byName.values.whereType<Track>().toList();
  final played = songs.where((t) => counts.containsKey(key(t))).toList()
    ..sort((a, b) {
      final left = counts[key(a)]!;
      final right = counts[key(b)]!;
      final order = right.count.compareTo(left.count);
      return order != 0 ? order : right.last.compareTo(left.last);
    });
  final day = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(1970)).inDays;
  final week = day - now.weekday + 1;
  final daily = played.take(40).toList()..shuffle(Random(day));
  final artists = played.map((t) => key(t).$2).toSet();
  final weekly = songs.where((t) =>
      artists.contains(key(t).$2) && !counts.containsKey(key(t))).toList()
    ..shuffle(Random(week));
  final seed = played.isEmpty ? null : played.first;
  final radio = seed == null ? <Track>[] :
      songs.where((t) => key(t).$2 == key(seed).$2).toList();
  radio.shuffle(Random(day));
  String? mood(Track t) {
    final tag = t.rawData?['mood'];
    return tag is String && tag.trim().isNotEmpty && tag.length <= 64
        ? tag.trim() : null;
  }
  final tags = played.map(mood).whereType<String>();
  final tag = tags.isEmpty ? null : tags.first;
  final moods = tag == null ? <Track>[] : songs.where((song) =>
      mood(song)?.toLowerCase() == tag.toLowerCase()).toList();
  final cutoff = now.subtract(const Duration(days: 7));
  final older = played.where((t) => !counts[key(t)]!.last.isAfter(cutoff)).toList()
    ..sort((a, b) => counts[key(a)]!.last.compareTo(counts[key(b)]!.last));
  final gems = played.where((t) => counts[key(t)]!.count == 1);

  _Selection mix(Iterable<Track> items, String en, String arabic) =>
      (songs: items.take(20).toList(), description: ar ? arabic : en);
  return {
    _Mix.daily: mix(daily, 'A daily shuffle of your most played songs.',
        'اختيار يومي عشوائي من أغانيك الأكثر استماعًا.'),
    _Mix.weekly: mix(weekly, 'Songs by familiar artists with no recorded play in 35 days.',
        'أغانٍ لفنانين تسمعهم لم يُسجّل لها استماع خلال ٣٥ يومًا.'),
    _Mix.artist: mix(radio, seed?.artist ?? 'Needs a matching play.',
        seed?.artist ?? 'يتطلب سجل استماع مطابقًا.'),
    _Mix.mood: mix(moods, tag ?? 'Needs a played song with a mood tag.',
        tag ?? 'يتطلب أغنية سابقة تحمل وسمًا للمزاج.'),
    _Mix.rediscover: mix(older, 'Last played 7–35 days ago.',
        'آخر استماع قبل ٧ إلى ٣٥ يومًا.'),
    _Mix.gems: mix(gems, 'Played once in the last 35 days.',
        'استمعت إليها مرة واحدة خلال ٣٥ يومًا.'),
  };
}

void showLocalMixes(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _MixSheet(),
  );
}

class _MixSheet extends StatefulWidget {
  const _MixSheet();

  @override
  State<_MixSheet> createState() => _MixSheetState();
}

class _MixSheetState extends State<_MixSheet> {
  bool _optedIn = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final enabled = !settings.privateListening && settings.recSourceEnabled;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: .68,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ar ? 'خلطات محلية' : 'Local mixes',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (!enabled)
                Expanded(child: SingleChildScrollView(child: Text(ar
                    ? 'الخلطات غير متاحة أثناء الاستماع الخاص أو عند إيقاف التوصيات.'
                    : 'Mixes are unavailable during private listening or when recommendations are off.')))
              else if (!_optedIn)
                Expanded(child: ListView(children: [
                  Text(ar
                      ? 'استخدم سجل آخر ٣٥ يومًا مع التنزيلات والمفضلة وقوائمك لهذا العرض فقط. يتم الاختيار على الجهاز. قد يحتاج التشغيل إلى اتصال بالمصدر.'
                      : 'Use 35 days of listening history with downloads, favourites and playlists for this view only. Selection runs on this device. Playback may contact a provider.'),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => setState(() => _optedIn = true),
                    child: Text(ar ? 'استخدم السجل هذه المرة' : 'Use history this time'),
                  ),
                ]))
              else
                const Expanded(child: _MixResults()),
            ],
          ),
        ),
      ),
    );
  }
}

class _MixResults extends StatelessWidget {
  const _MixResults();

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final library = context.watch<LocalLibraryService>();
    final history = context.watch<HistoryService>();
    final mixes = _buildMixes([
      ...context.watch<SettingsService>().getAvailableDownloadedTracks(),
      ...library.getFavourites(),
      for (final list in library.getLibraries()) ...library.getLibraryTracks(list.id),
    ], history, DateTime.now(), ar);
    return _MixBrowser(mixes: mixes);
  }
}

class _MixBrowser extends StatefulWidget {
  const _MixBrowser({required this.mixes});
  final Map<_Mix, _Selection> mixes;

  @override
  State<_MixBrowser> createState() => _MixBrowserState();
}

class _MixBrowserState extends State<_MixBrowser> {
  _Mix selected = _Mix.daily;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final mix = widget.mixes[selected]!;
    final tracks = mix.songs;
    return ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final kind in _Mix.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(ar ? kind.ar : kind.en),
                  selected: kind == selected,
                  onSelected: (_) => setState(() => selected = kind),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Text(mix.description),
        const SizedBox(height: 12),
        if (tracks.isEmpty)
          Text(ar ? 'لا توجد أغانٍ مطابقة في مجموعتك.' : 'No matching songs in your collection.'),
        for (var i = 0; i < tracks.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.play_circle_outline),
            title: Text(tracks[i].title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(tracks[i].artist, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () {
              final settings = context.read<SettingsService>();
              if (settings.privateListening || !settings.recSourceEnabled) return;
              context.read<AudioPlayerService>().playAll(tracks, startIndex: i);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }
}
