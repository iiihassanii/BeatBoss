import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/recommendations/resolved_shelf.dart';
import '../../../core/recommendations/track_matching.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/monochrome_theme.dart';
import '../../shared/media_card.dart' show CoverArt;
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

const _monoGap = SizedBox(height: 18);

/// Monochrome Home — Compact composition.
///
/// A dense, type-first index: numbered rows, a tracked metadata column and an
/// explicit marker on the current track. Artwork stays small and square so the
/// page reads as a list of music rather than a wall of covers. State is always
/// written out ("PLAYING", "SAVED") because the identity has no hue to lean on.
class MonochromeHomeView extends StatelessWidget {
  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  const MonochromeHomeView({
    super.key,
    required this.controller,
    required this.recent,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = AppStrings.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return RefreshIndicator(
      onRefresh: () => controller.refresh(force: true),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final c = controller;
          final loggedOut = !c.personal;
          final picks = _monoPickEntries(c, recent);
          final source = c.personal ? c.recommended : c.charts;

          return SilkyScroll(
            builder: (context, scrollController, physics, _) => CustomScrollView(
              controller: scrollController,
              cacheExtent: 320,
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    topInset > 14 ? topInset + 4 : 14,
                    18,
                    28,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _MonoHeader(
                        isDark: isDark,
                        title: s.home,
                        count: picks.length + recent.length,
                        onNavigate: onNavigate,
                      ),
                      const SizedBox(height: 14),
                      const _MonoNowStrip(),
                      HomeOrderedSections(
                        spacing: 18,
                        sections: {
                          if (picks.isNotEmpty)
                            HomeBlock.picks: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const _MonoRule(),
                                _MonoSectionLabel(
                                  isDark: isDark,
                                  label: s.quickPicks,
                                  detail:
                                      picks.length.toString().padLeft(2, '0'),
                                ),
                                for (var i = 0; i < picks.length; i++) ...[
                                  _MonoPickRow(
                                    isDark: isDark,
                                    entry: picks[i],
                                    ordinal: i + 1,
                                    onTap: () => _playPick(
                                        context, picks, picks[i], source),
                                  ),
                                  if (i != picks.length - 1)
                                    const _MonoRule(),
                                ],
                              ],
                            ),
                          HomeBlock.playlists: const HomePlaylistsSection(),
                          if (c.sourceEnabled)
                            HomeBlock.mixes: MadeForYouSection(controller: c),
                          if (c.sourceEnabled)
                            HomeBlock.related: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < c.because.length; i++) ...[
                                  if (i > 0) _monoGap,
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty) _monoGap,
                                  FansSection(
                                      shelf: fans, artist: c.fansArtist),
                                ],
                              ],
                            ),
                          if (c.sourceEnabled)
                            HomeBlock.charts: ChartsSection(controller: c),
                          if (recent.isNotEmpty)
                            HomeBlock.recent:
                                RecentlyPlayedSection(recent: recent),
                          HomeBlock.catalog: AddonCatalogSection(controller: c),
                          HomeBlock.tags: TagSections(controller: c),
                          HomeBlock.downloads: const HomeOfflineSection(),
                        },
                      ),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading)
                        const _MonoEmptyState(),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonoHeader extends StatelessWidget {
  final bool isDark;
  final String title;
  final int count;
  final ValueChanged<int>? onNavigate;

  const _MonoHeader({
    required this.isDark,
    required this.title,
    required this.count,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final muted = MonochromeTheme.mutedText(isDark);
    final ink = MonochromeTheme.ink(isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: double.infinity, child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'BEATBOSS / 01',
              style: MonochromeTheme.metaStyle(isDark: isDark, color: muted),
            ),
            Text(
              _caption(context, '$count ITEMS', 'العناصر $count'),
              style: MonochromeTheme.metaStyle(isDark: isDark, color: muted),
            ),
          ],
        )),
        const SizedBox(height: 8),
        Text(
          title.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MonochromeTheme.displayStyle(isDark: isDark, fontSize: 32),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _MonoIconAction(
              icon: Icons.search,
              isDark: isDark,
              label: AppStrings.of(context).search.toUpperCase(),
              onTap: () => onNavigate?.call(3),
            ),
            const SizedBox(width: 8),
            _MonoIconAction(
              icon: Icons.library_music_outlined,
              isDark: isDark,
              label: AppStrings.of(context).library.toUpperCase(),
              onTap: () => onNavigate?.call(1),
            ),
            const SizedBox(width: 8),
            _MonoIconAction(
              icon: Icons.tune,
              isDark: isDark,
              label: AppStrings.of(context).settings.toUpperCase(),
              onTap: () => onNavigate?.call(2),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: ink),
      ],
    );
  }
}

class _MonoIconAction extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final String label;
  final VoidCallback onTap;

  const _MonoIconAction({
    required this.icon,
    required this.isDark,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = MonochromeTheme.ink(isDark);
    return Expanded(
      child: Semantics(
        label: label,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              border: Border.all(color: MonochromeTheme.border(isDark)),
              borderRadius:
                  BorderRadius.circular(MonochromeTheme.radiusSmall),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: ink),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MonochromeTheme.metaStyle(
                      isDark: isDark,
                      fontSize: 9.5,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact "what is playing right now" strip with an explicit state tag.
class _MonoNowStrip extends StatelessWidget {
  const _MonoNowStrip();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final snap = context.select<AudioPlayerService,
        ({Track? track, bool playing})>(
      (p) => (track: p.currentTrack, playing: p.isPlaying),
    );
    final track = snap.track;
    if (track == null) return const SizedBox.shrink();
    final ink = MonochromeTheme.ink(isDark);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // A drawn triangle rather than the marker glyph: U+25B8 is in none of
          // the bundled fonts, so it would depend on a platform fallback font.
          Icon(Icons.play_arrow_rounded, size: 15, color: ink),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MonochromeTheme.displayStyle(
                isDark: isDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                height: 1.3,
                color: ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          MonochromeTag(
            snap.playing ? _caption(context, 'PLAYING', 'يعمل') : _caption(context, 'PAUSED', 'متوقف'),
            isDark: isDark,
            selected: snap.playing,
          ),
        ],
      ),
    );
  }
}

class _MonoSectionLabel extends StatelessWidget {
  final bool isDark;
  final String label;
  final String? detail;

  const _MonoSectionLabel({
    required this.isDark,
    required this.label,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final muted = MonochromeTheme.mutedText(isDark);
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: MonochromeTheme.metaStyle(
                isDark: isDark,
                fontSize: 11,
                color: MonochromeTheme.ink(isDark),
              ),
            ),
          ),
          if (detail != null)
            Text(
              detail!,
              style: MonochromeTheme.metaStyle(isDark: isDark, color: muted),
            ),
        ],
      ),
    );
  }
}

class _MonoRule extends StatelessWidget {
  const _MonoRule();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(height: 1, color: MonochromeTheme.border(isDark));
  }
}

class _MonoPickRow extends StatelessWidget {
  final bool isDark;
  final _MonoPick entry;
  final int ordinal;
  final VoidCallback onTap;

  const _MonoPickRow({
    required this.isDark,
    required this.entry,
    required this.ordinal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = MonochromeTheme.mutedText(isDark);
    final ink = MonochromeTheme.ink(isDark);
    final currentId =
        context.select<AudioPlayerService, String?>((p) => p.currentTrack?.id);
    final playing = entry.trackId != null && entry.trackId == currentId;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(
                playing ? MonochromeTheme.marker : ordinal.toString().padLeft(2, '0'),
                style: MonochromeTheme.metaStyle(
                  isDark: isDark,
                  fontSize: 11,
                  color: playing ? ink : muted,
                ),
              ),
            ),
            SizedBox(
              width: 34,
              height: 34,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(MonochromeTheme.radiusSmall),
                child: CoverArt(
                  imageUrl: entry.imageUrl,
                  seed: entry.title,
                  cacheWidth: 96,
                  iconSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MonochromeTheme.displayStyle(
                      isDark: isDark,
                      fontSize: 14,
                      fontWeight: playing ? FontWeight.w800 : FontWeight.w600,
                      letterSpacing: -0.2,
                      height: 1.25,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MonochromeTheme.metaStyle(
                      isDark: isDark,
                      fontSize: 10,
                      letterSpacing: 0.6,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            if (playing)
              MonochromeTag(_caption(context, 'ON', 'يعمل'), isDark: isDark, selected: true),
          ],
        ),
      ),
    );
  }
}

class _MonoEmptyState extends StatelessWidget {
  const _MonoEmptyState();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = MonochromeTheme.mutedText(isDark);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 36),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: MonochromeTheme.border(isDark)),
        borderRadius: BorderRadius.circular(MonochromeTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _caption(context, '00 / EMPTY', '٠٠ / فارغ'),
            style: MonochromeTheme.metaStyle(isDark: isDark, color: muted),
          ),
          const SizedBox(height: 8),
          Text(
            _caption(context, 'Nothing here yet', 'لا يوجد محتوى بعد'),
            style: MonochromeTheme.displayStyle(isDark: isDark, fontSize: 17),
          ),
          const SizedBox(height: 4),
          Text(
            _caption(context, 'Play a song to start the index.', 'شغّل أغنية لتظهر في الفهرس.'),
            style: MonochromeTheme.bodyStyle(
              isDark: isDark,
              fontSize: 12,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonoPick {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String? trackId;
  final Track? track;
  final int? shelfIndex;

  const _MonoPick({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.trackId,
    required this.track,
    required this.shelfIndex,
  });
}

List<_MonoPick> _monoPickEntries(HomeController controller, List<Track> recent) {
  final source = controller.personal ? controller.recommended : controller.charts;
  final seen = <String>{};
  final picks = <_MonoPick>[];
  for (final track in recent.take(4)) {
    if (!seen.add(matchKey(track.artist, track.title))) continue;
    picks.add(_MonoPick(
      title: track.title,
      subtitle: track.artist,
      imageUrl: track.albumCover,
      trackId: track.id,
      track: track,
      shelfIndex: null,
    ));
  }
  for (final item in source.items) {
    if (picks.length >= 10) break;
    if (!seen.add(matchKey(item.rec.artist, item.rec.title))) continue;
    picks.add(_MonoPick(
      title: item.track?.title ?? item.rec.title,
      subtitle: item.track?.artist ?? item.rec.artist,
      imageUrl: item.track?.albumCover ?? item.rec.imageUrl,
      trackId: item.track?.id,
      track: item.track,
      shelfIndex: item.index,
    ));
  }
  return picks;
}

void _playPick(
  BuildContext context,
  List<_MonoPick> picks,
  _MonoPick pick,
  ResolvedShelf source,
) {
  if (pick.track != null) {
    final tracks = picks.map((p) => p.track).whereType<Track>().toList();
    final index = tracks.indexWhere((t) => t.id == pick.track!.id);
    context
        .read<AudioPlayerService>()
        .playAll(tracks, startIndex: index < 0 ? 0 : index);
    return;
  }
  if (pick.shelfIndex != null) {
    playShelfIndex(context, source, pick.shelfIndex!);
  }
}

String _caption(BuildContext context, String english, String arabic) =>
    Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;
