import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/history_service.dart';
import '../../core/services/listening_stats.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/liquid_theme.dart';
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
    final colors = Theme.of(context).colorScheme;
    Widget panel(Widget child) => liquid
        ? LiquidGlassTheme.glassCard(child: child)
        : Card(margin: EdgeInsets.zero, child: child);

    Widget ranking(String label, List<PlayCount> rows) => panel(Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(label,
                    style: Theme.of(context).textTheme.titleMedium)),
            for (var i = 0; i < rows.length; i++)
              ListTile(
                leading: Text('${i + 1}'.padLeft(2, '0'),
                    style: TextStyle(
                        color: colors.primary, fontWeight: FontWeight.w700)),
                title: Text(rows[i].name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: rows[i].subtitle?.isNotEmpty == true
                    ? Text(rows[i].subtitle!,
                        maxLines: 1, overflow: TextOverflow.ellipsis)
                    : null,
                trailing: Text(
                    '${rows[i].count} ${rows[i].count == 1 ? 'play' : 'plays'}'),
              ),
          ],
        ));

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
            ranking('Top artists', summary.topArtists),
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
