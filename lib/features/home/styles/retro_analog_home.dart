import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/retro_analog_theme.dart';
import '../../shared/continuity/now_playing_journey.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

const _retroGap = SizedBox(height: 24);

/// Retro Analog Home: a deck console. A printed label plate for the heading, a
/// live "now spinning" readout and the shared BeatBoss shelves below it, so the
/// identity lives in the composition rather than in a recoloured copy of Home.
class RetroAnalogHomeView extends StatelessWidget {
  const RetroAnalogHomeView({
    super.key,
    required this.controller,
    required this.recent,
    this.onNavigate,
  });

  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = AppStrings.of(context);
    final rule = RetroAnalogTheme.rule(isDark);

    return RefreshIndicator(
      onRefresh: () => controller.refresh(force: true),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final c = controller;
          final loggedOut = !c.personal;

          return SilkyScroll(
            builder: (context, scrollController, physics, _) => CustomScrollView(
              controller: scrollController,
              cacheExtent: 350,
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.paddingOf(context).top > 14
                        ? MediaQuery.paddingOf(context).top + 6
                        : 16,
                    20,
                    32,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _HomePlate(
                        title: s.home,
                        isDark: isDark,
                        onNavigate: onNavigate,
                      ),
                      const SizedBox(height: 14),
                      _NowSpinningStrip(isDark: isDark),
                      const SizedBox(height: 18),
                      HomeOrderedSections(
                        spacing: 24,
                        sections: {
                          HomeBlock.picks: QuickPicksSection(
                              controller: c, recent: recent),
                          HomeBlock.playlists: const HomePlaylistsSection(),
                          if (c.sourceEnabled)
                            HomeBlock.charts: ChartsSection(controller: c),
                          if (c.sourceEnabled)
                            HomeBlock.mixes: MadeForYouSection(controller: c),
                          if (c.sourceEnabled)
                            HomeBlock.related: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < c.because.length; i++) ...[
                                  if (i > 0) _retroGap,
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty) _retroGap,
                                  FansSection(
                                      shelf: fans, artist: c.fansArtist),
                                ],
                              ],
                            ),
                          HomeBlock.recent:
                              RecentlyPlayedSection(recent: recent),
                          HomeBlock.catalog: AddonCatalogSection(controller: c),
                          HomeBlock.tags: TagSections(controller: c),
                          HomeBlock.downloads: const HomeOfflineSection(),
                        },
                      ),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading) ...[
                        const SizedBox(height: 26),
                        _EmptyPlate(isDark: isDark),
                      ],
                      const SizedBox(height: 20),
                      Divider(color: rule, height: 1),
                      const SizedBox(height: 16),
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

/// The printed plate that carries the page title and the three console knobs.
class _HomePlate extends StatelessWidget {
  const _HomePlate({
    required this.title,
    required this.isDark,
    required this.onNavigate,
  });

  final String title;
  final bool isDark;
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final ink = RetroAnalogTheme.paperInk(isDark);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: RetroAnalogTheme.labelStrip(isDark),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _caption(context, 'SIDE A · 33⅓ RPM', 'الوجه أ · ٣٣⅓ دورة/دقيقة'),
                  style: RetroAnalogTheme.labelStyle(
                    isDark: isDark,
                    fontSize: 9,
                    color: ink.withValues(alpha: .68),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: RetroAnalogTheme.displayStyle(
                    isDark: isDark,
                    fontSize: 27,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          _Knob(
            isDark: isDark,
            icon: Icons.search_rounded,
            tooltip: AppStrings.of(context).search,
            onTap: onNavigate == null ? null : () => onNavigate!.call(3),
          ),
          _Knob(
            isDark: isDark,
            icon: Icons.library_music_outlined,
            tooltip: AppStrings.of(context).library,
            onTap: onNavigate == null ? null : () => onNavigate!.call(1),
          ),
          _Knob(
            isDark: isDark,
            icon: Icons.tune_rounded,
            tooltip: AppStrings.of(context).settings,
            onTap: onNavigate == null ? null : () => onNavigate!.call(2),
          ),
        ],
      ),
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({
    required this.isDark,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final bool isDark;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = RetroAnalogTheme.paperInk(isDark);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: InkResponse(
            onTap: onTap,
            radius: 26,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RetroAnalogTheme.metal(isDark).withValues(alpha: .22),
                border: Border.all(color: ink.withValues(alpha: .45), width: 1),
              ),
              child: Icon(icon, size: 18, color: ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deck readout: the real track and the real transport state, with one action.
/// Hidden entirely when nothing is loaded, so it never shows a fake title.
class _NowSpinningStrip extends StatelessWidget {
  const _NowSpinningStrip({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final track =
        context.select<AudioPlayerService, Track?>((p) => p.currentTrack);
    if (track == null) return const SizedBox.shrink();
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);
    final player = context.read<AudioPlayerService>();
    // The strip sits on a dark raised surface, so it cannot use the paper ink
    // meant for the cream plates: that is dark brown on dark brown.
    final ink = isDark
        ? Theme.of(context).colorScheme.onSurface
        : RetroAnalogTheme.paperInk(isDark);
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: RetroAnalogTheme.surfaceRaised(isDark),
        borderRadius: RetroAnalogTheme.borderRadius,
        border: Border.all(color: RetroAnalogTheme.rule(isDark), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.album_rounded, size: 16, color: ink.withValues(alpha: .6)),
          const SizedBox(width: 8),
          Text(
            isBuffering ? _caption(context, 'CUEING', 'تحميل') : isPlaying ? _caption(context, 'SPINNING', 'يعمل') : _caption(context, 'PAUSED', 'متوقف'),
            style: RetroAnalogTheme.labelStyle(
              isDark: isDark,
              fontSize: 9,
              color: isBuffering || isPlaying ? accent : ink,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${track.title} · ${track.artist}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: RetroAnalogTheme.displayStyle(
                isDark: isDark,
                fontSize: 13,
                color: ink,
              ),
            ),
          ),
          IconButton(
            tooltip: isPlaying ? AppStrings.of(context).pauseLabel : AppStrings.of(context).playLabel,
            visualDensity: VisualDensity.compact,
            onPressed: player.togglePlayPause,
            icon: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: ink,
              size: 20,
            ),
          ),
          IconButton(
            tooltip: _caption(context, 'Open deck', 'فتح المشغّل'),
            visualDensity: VisualDensity.compact,
            onPressed: () => NowPlayingJourney.open(context, entry: NowPlayingEntry.surface),
            icon: Icon(Icons.unfold_more_rounded,
                color: ink.withValues(alpha: .7), size: 20),
          ),
        ],
      ),
    );
  }
}

class _EmptyPlate extends StatelessWidget {
  const _EmptyPlate({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final ink = RetroAnalogTheme.paperInk(isDark);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: RetroAnalogTheme.labelStrip(isDark),
      child: Column(
        children: [
          Icon(Icons.radio_rounded, size: 34, color: ink.withValues(alpha: .7)),
          const SizedBox(height: 10),
          Text(
            _caption(context, 'NO TAPE LOADED', 'لا يوجد شريط'),
            style: RetroAnalogTheme.labelStyle(
              isDark: isDark,
              fontSize: 11,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _caption(context, 'Play a track to start the reels.', 'شغّل أغنية لتدور البكرات.'),
            textAlign: TextAlign.center,
            style: RetroAnalogTheme.displayStyle(
              isDark: isDark,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: ink.withValues(alpha: .75),
            ),
          ),
        ],
      ),
    );
  }
}

String _caption(BuildContext context, String english, String arabic) =>
    Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;
