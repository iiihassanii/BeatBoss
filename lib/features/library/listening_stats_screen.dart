import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/history_service.dart';
import '../../core/services/listening_stats.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/liquid_theme.dart';
import '../shared/universal_image.dart';
import '../shared/shelf_section.dart';
import '../shared/media_card.dart' show MediaCard;
import '../../core/theme/app_theme.dart' show AppUiStyle;

class ListeningStatsScreen extends StatefulWidget {
  const ListeningStatsScreen({super.key});

  @override
  State<ListeningStatsScreen> createState() => _ListeningStatsScreenState();
}

class _ListeningStatsScreenState extends State<ListeningStatsScreen> {
  int days = 7;

  @override
  Widget build(BuildContext context) {
    final liquid =
        context.watch<SettingsService>().uiStyle == AppUiStyle.liquid;
    final summary = context.watch<HistoryService>().listeningSummary(days);
    Widget panel(Widget child) => liquid
        ? LiquidGlassTheme.glassCard(child: child)
        : Card(margin: EdgeInsets.zero, child: child);

    Widget ranking(String label, List<PlayCount> rows, {bool artist = false}) =>
        ShelfSection(
          title: label,
          itemWidth: MediaCard.width,
          height: artist ? 214 : 222,
          children: [
            for (var i = 0; i < rows.length; i++)
              _ListeningArtworkCard(
                  item: rows[i], rank: i + 1, artist: artist, liquid: liquid),
          ],
        );

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16,
          liquid ? LiquidGlassTheme.scrollBottomClearance(context) : 112),
      children: [
        Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('Last 7 days')),
                ButtonSegment(value: 30, label: Text('Last 30 days')),
              ],
              selected: {days},
              onSelectionChanged: (value) =>
                  setState(() => days = value.single),
            )),
        const SizedBox(height: 16),
        panel(Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${summary.plays}',
                    style: Theme.of(context).textTheme.displaySmall),
                Text(summary.plays == 1 ? 'Play' : 'Plays'),
                if (summary.plays > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                      '${summary.tracks} ${summary.tracks == 1 ? 'track' : 'tracks'} · '
                      '${summary.artists} ${summary.artists == 1 ? 'artist' : 'artists'}'),
                ],
              ],
            ))),
        const SizedBox(height: 14),
        if (summary.plays == 0)
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                  'Play at least 10 seconds of a song to start seeing your stats.'))
        else ...[
          ranking('Top tracks', summary.topTracks),
          const SizedBox(height: 12),
          if (summary.topArtists.isNotEmpty)
            ranking('Top artists', summary.topArtists, artist: true),
          const SizedBox(height: 14),
        ],
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
                kIsWeb
                    ? 'Stats are kept for this session only.'
                    : 'Stored on this device. Only plays since this feature was added are counted.',
                style: Theme.of(context).textTheme.bodySmall)),
      ],
    );
  }
}

class _ListeningArtworkCard extends StatelessWidget {
  const _ListeningArtworkCard(
      {required this.item,
      required this.rank,
      required this.artist,
      required this.liquid});

  final PlayCount item;
  final int rank;
  final bool artist;
  final bool liquid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final initials = item.name.trim().isEmpty
        ? '?'
        : item.name.trim().characters.first.toUpperCase();
    final rounded = BorderRadius.circular(artist ? MediaCard.width : 16);
    final fallback = ColoredBox(
        color: colors.primary.withValues(alpha: .15),
        child: Center(
            child: artist
                ? Text(initials,
                    style: theme.textTheme.headlineLarge
                        ?.copyWith(color: colors.onSurface))
                : Icon(Icons.music_note_rounded,
                    size: 42, color: colors.onSurfaceVariant)));
    final body = Column(
      crossAxisAlignment:
          artist ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
                borderRadius: rounded,
                child: Stack(fit: StackFit.expand, children: [
                  if (item.artwork case final String photo)
                    AppArtworkImage(
                        imageUrl: photo,
                        memCacheWidth: 450,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => fallback,
                        errorWidget: (_, __, ___) => fallback)
                  else
                    fallback,
                  Positioned(
                      top: artist ? 20 : 7,
                      left: artist ? 21 : 7,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                              color: const Color(0xCD10131A),
                              borderRadius: BorderRadius.circular(99)),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              child: Text('#$rank',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700))))),
                ]))),
        const SizedBox(height: 7),
        Text(item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: artist ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        if (!artist && item.subtitle?.isNotEmpty == true)
          Text(item.subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall),
        Text('${item.count} ${item.count == 1 ? 'play' : 'plays'}',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant)),
      ],
    );
    if (artist) return SizedBox(width: MediaCard.width, child: body);
    if (liquid)
      return LiquidGlassTheme.glassSurface(
          width: MediaCard.width,
          radius: 16,
          padding: const EdgeInsets.all(8),
          child: body);
    return SizedBox(
        width: MediaCard.width,
        child: Card(
            margin: EdgeInsets.zero,
            child: Padding(padding: const EdgeInsets.all(8), child: body)));
  }
}
