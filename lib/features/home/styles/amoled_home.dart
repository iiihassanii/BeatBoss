import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/recommendations/resolved_shelf.dart';
import '../../../core/recommendations/track_matching.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/amoled_theme.dart';
import '../../shared/media_card.dart' show CoverArt;
import '../../shared/marquee_text.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

/// AMOLED Black Home — Minimal composition.
///
/// One hero (the track you were last playing), then plain rows separated by
/// hairlines. No cards, no shadows, no coloured chrome: the cover art and the
/// type carry the page. Recommendations below reuse the shared production
/// shelves so every existing behaviour stays reachable.
class AmoledHomeView extends StatelessWidget {
  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  const AmoledHomeView({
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
          final picks = _amoledPickEntries(c, recent);
          final source = c.personal ? c.recommended : c.charts;

          return SilkyScroll(
            builder: (context, scrollController, physics, _) => CustomScrollView(
              controller: scrollController,
              cacheExtent: 350,
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    topInset > 14 ? topInset + 6 : 16,
                    20,
                    32,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _AmoledHeader(
                        isDark: isDark,
                        title: s.home,
                        onNavigate: onNavigate,
                      ),
                      const SizedBox(height: 22),
                      if (recent.isNotEmpty) ...[
                        _AmoledHero(
                          isDark: isDark,
                          track: recent.first,
                          onPlay: () => context
                              .read<AudioPlayerService>()
                              .playAll(recent, startIndex: 0),
                        ),
                        const SizedBox(height: 28),
                      ],
                      HomeOrderedSections(
                        spacing: 26,
                        sections: {
                          if (picks.isNotEmpty)
                            HomeBlock.picks: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _AmoledSectionTitle(
                                  isDark: isDark,
                                  eyebrow: s.quickPicks,
                                  detail: '${picks.length}',
                                ),
                                const SizedBox(height: 6),
                                for (var i = 0; i < picks.length; i++) ...[
                                  _AmoledPickRow(
                                    isDark: isDark,
                                    entry: picks[i],
                                    onTap: () => _playPick(
                                        context, picks, picks[i], source),
                                  ),
                                  if (i != picks.length - 1)
                                    Divider(
                                      height: AmoledTheme.hairline,
                                      thickness: AmoledTheme.hairline,
                                      color: AmoledTheme.separator(isDark),
                                    ),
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
                                  if (i > 0) const SizedBox(height: 26),
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty)
                                    const SizedBox(height: 26),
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
                          HomeBlock.catalog:
                              AddonCatalogSection(controller: c),
                          HomeBlock.tags: TagSections(controller: c),
                          HomeBlock.downloads: const HomeOfflineSection(),
                        },
                      ),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading)
                        _AmoledEmptyState(isDark: isDark),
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

class _AmoledHeader extends StatelessWidget {
  final bool isDark;
  final String title;
  final ValueChanged<int>? onNavigate;

  const _AmoledHeader({
    required this.isDark,
    required this.title,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AmoledTheme.mutedText(isDark);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BEATBOSS',
                style: AmoledTheme.bodyStyle(
                  isDark: isDark,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.0,
                  color: muted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: AmoledTheme.displayStyle(isDark: isDark, fontSize: 28),
              ),
            ],
          ),
        ),
        _AmoledIconAction(
          icon: Icons.search,
          label: AppStrings.of(context).search,
          isDark: isDark,
          onTap: () => onNavigate?.call(3),
        ),
        const SizedBox(width: 4),
        _AmoledIconAction(
          icon: Icons.library_music_outlined,
          label: AppStrings.of(context).library,
          isDark: isDark,
          onTap: () => onNavigate?.call(1),
        ),
        const SizedBox(width: 4),
        _AmoledIconAction(
          icon: Icons.tune,
          label: AppStrings.of(context).settings,
          isDark: isDark,
          onTap: () => onNavigate?.call(2),
        ),
      ],
    );
  }
}

class _AmoledIconAction extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  final String label;

  const _AmoledIconAction({
    required this.label,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 19, color: AmoledTheme.mutedText(isDark)),
    );
  }
}

class _AmoledHero extends StatelessWidget {
  final bool isDark;
  final Track track;
  final VoidCallback onPlay;

  const _AmoledHero({
    required this.isDark,
    required this.track,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AmoledTheme.resolveAccent(
      Theme.of(context).colorScheme.primary,
      isDark,
    );
    final muted = AmoledTheme.mutedText(isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _caption(context, 'CONTINUE', 'متابعة الاستماع'),
          style: AmoledTheme.bodyStyle(
            isDark: isDark,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.0,
            color: muted,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final size =
                constraints.maxWidth.clamp(0.0, 320.0).toDouble();
            return ClipRRect(
              borderRadius: BorderRadius.circular(AmoledTheme.radius),
              child: SizedBox(
                width: size,
                height: size,
                child: CoverArt(
                  imageUrl: track.albumCover,
                  seed: track.title,
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                      .round(),
                  iconSize: 44,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        MarqueeText(
          track.title,
          style: AmoledTheme.displayStyle(
            isDark: isDark,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AmoledTheme.bodyStyle(
            isDark: isDark,
            fontSize: 13,
            color: muted,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: onPlay,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: accent.computeLuminance() >= .179
                      ? Colors.black
                      : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AmoledTheme.radiusSmall),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                icon: const Icon(Icons.play_arrow, size: 20),
                label: Text(AppStrings.of(context).playLabel),
              ),
            ),
            if (track.albumTitle?.trim().isNotEmpty ?? false) ...[
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  track.albumTitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AmoledTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _AmoledSectionTitle extends StatelessWidget {
  final bool isDark;
  final String eyebrow;
  final String? detail;

  const _AmoledSectionTitle({
    required this.isDark,
    required this.eyebrow,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            eyebrow,
            style: AmoledTheme.displayStyle(
              isDark: isDark,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (detail != null)
          Text(
            detail!,
            style: AmoledTheme.bodyStyle(
              isDark: isDark,
              fontSize: 11,
              letterSpacing: 1.0,
              color: AmoledTheme.mutedText(isDark),
            ),
          ),
      ],
    );
  }
}

class _AmoledPickRow extends StatelessWidget {
  final bool isDark;
  final _AmoledPick entry;
  final VoidCallback onTap;

  const _AmoledPickRow({
    required this.isDark,
    required this.entry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AmoledTheme.resolveAccent(
      Theme.of(context).colorScheme.primary,
      isDark,
    );
    final muted = AmoledTheme.mutedText(isDark);
    final currentId =
        context.select<AudioPlayerService, String?>((p) => p.currentTrack?.id);
    final playing = entry.trackId != null && entry.trackId == currentId;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AmoledTheme.radiusSmall),
                child: CoverArt(
                  imageUrl: entry.imageUrl,
                  seed: entry.title,
                  cacheWidth: 120,
                  iconSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AmoledTheme.displayStyle(
                      isDark: isDark,
                      fontSize: 14.5,
                      fontWeight:
                          playing ? FontWeight.w600 : FontWeight.w500,
                      height: 1.3,
                      color: playing ? accent : AmoledTheme.ink(isDark),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AmoledTheme.bodyStyle(
                      isDark: isDark,
                      fontSize: 12,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            if (playing)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Icon(Icons.graphic_eq, size: 16, color: accent),
              ),
          ],
        ),
      ),
    );
  }
}

class _AmoledEmptyState extends StatelessWidget {
  final bool isDark;

  const _AmoledEmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final muted = AmoledTheme.mutedText(isDark);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 44),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        border: Border.all(
          color: AmoledTheme.separator(isDark),
          width: AmoledTheme.hairline,
        ),
        borderRadius: BorderRadius.circular(AmoledTheme.radius),
      ),
      child: Column(
        children: [
          Icon(Icons.music_note, size: 26, color: muted),
          const SizedBox(height: 12),
          Text(
            AppStrings.of(context).nothingPlaying,
            style: AmoledTheme.displayStyle(
              isDark: isDark,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _caption(context, 'Start a song and it will wait for you here.', 'شغّل أغنية لتظهر هنا عند عودتك.'),
            textAlign: TextAlign.center,
            style: AmoledTheme.bodyStyle(isDark: isDark, fontSize: 12.5, color: muted),
          ),
        ],
      ),
    );
  }
}

/// One row in the Minimal pick list. Mirrors the production quick picks: the
/// last few played tracks first, then recommendation entries, resolved on tap.
class _AmoledPick {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final String? trackId;
  final Track? track;
  final int? shelfIndex;

  const _AmoledPick({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.trackId,
    required this.track,
    required this.shelfIndex,
  });
}

List<_AmoledPick> _amoledPickEntries(HomeController controller, List<Track> recent) {
  final source = controller.personal ? controller.recommended : controller.charts;
  final seen = <String>{};
  final picks = <_AmoledPick>[];
  for (final track in recent.take(4)) {
    if (!seen.add(matchKey(track.artist, track.title))) continue;
    picks.add(_AmoledPick(
      title: track.title,
      subtitle: track.artist,
      imageUrl: track.albumCover,
      trackId: track.id,
      track: track,
      shelfIndex: null,
    ));
  }
  for (final item in source.items) {
    if (picks.length >= 8) break;
    if (!seen.add(matchKey(item.rec.artist, item.rec.title))) continue;
    picks.add(_AmoledPick(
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
  List<_AmoledPick> picks,
  _AmoledPick pick,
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
