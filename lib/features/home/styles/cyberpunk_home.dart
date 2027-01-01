import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/cyberpunk_theme.dart';
import '../../shared/continuity/now_playing_journey.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

const _cyberGap = SizedBox(height: 24);

/// Cyberpunk Home: an instrument panel. A status band reports real counts and
/// the real playback state, then the shared BeatBoss shelves follow on the same
/// grid, so the identity comes from structure and readouts rather than a tint.
class CyberpunkHomeView extends StatelessWidget {
  const CyberpunkHomeView({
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
    final grid = CyberpunkTheme.grid(isDark);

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
                    18,
                    MediaQuery.paddingOf(context).top > 14
                        ? MediaQuery.paddingOf(context).top + 6
                        : 16,
                    18,
                    32,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _PanelHeader(
                        title: s.home,
                        isDark: isDark,
                        onNavigate: onNavigate,
                      ),
                      const SizedBox(height: 10),
                      _ReadoutBand(
                        isDark: isDark,
                        tracks: c.catalogTracks.length,
                        recentCount: recent.length,
                      ),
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
                                  if (i > 0) _cyberGap,
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty) _cyberGap,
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
                        const SizedBox(height: 24),
                        _NoSignalPanel(isDark: isDark),
                      ],
                      const SizedBox(height: 20),
                      Container(height: 1, color: grid),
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

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    required this.title,
    required this.isDark,
    required this.onNavigate,
  });

  final String title;
  final bool isDark;
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final muted = CyberpunkTheme.mutedText(isDark);
    return Row(
      children: [
        Container(width: 3, height: 34, color: accent),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _caption(context, 'BEATBOSS // SYSTEM', 'BEATBOSS // النظام'),
                style: CyberpunkTheme.labelStyle(
                  isDark: isDark,
                  fontSize: 9,
                  letterSpacing: 1.8,
                  color: muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title.toUpperCase(),
                style: CyberpunkTheme.displayStyle(
                  isDark: isDark,
                  fontSize: 24,
                ),
              ),
            ],
          ),
        ),
        _PanelKey(
          isDark: isDark,
          icon: Icons.search_rounded,
          label: AppStrings.of(context).search,
          onTap: onNavigate == null ? null : () => onNavigate!.call(3),
        ),
        const SizedBox(width: 6),
        _PanelKey(
          isDark: isDark,
          icon: Icons.library_music_outlined,
          label: AppStrings.of(context).library,
          onTap: onNavigate == null ? null : () => onNavigate!.call(1),
        ),
        const SizedBox(width: 6),
        _PanelKey(
          isDark: isDark,
          icon: Icons.tune_rounded,
          label: AppStrings.of(context).settings,
          onTap: onNavigate == null ? null : () => onNavigate!.call(2),
        ),
      ],
    );
  }
}

class _PanelKey extends StatelessWidget {
  const _PanelKey({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool isDark;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: CyberpunkTheme.surfaceRaised(isDark),
            border: Border.all(color: CyberpunkTheme.grid(isDark), width: 1),
          ),
          child: Icon(icon, size: 18, color: accent),
        ),
      ),
    );
  }
}

/// Real numbers only: catalogue size and recent count, plus the transport state
/// of the track that is actually loaded.
class _ReadoutBand extends StatelessWidget {
  const _ReadoutBand({
    required this.isDark,
    required this.tracks,
    required this.recentCount,
  });

  final bool isDark;
  final int tracks;
  final int recentCount;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final muted = CyberpunkTheme.mutedText(isDark);
    final hasTrack =
        context.select<AudioPlayerService, bool>((p) => p.currentTrack != null);
    final isPlaying =
        context.select<AudioPlayerService, bool>((p) => p.isPlaying);
    final isBuffering =
        context.select<AudioPlayerService, bool>((p) => p.isBuffering);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: CyberpunkTheme.surfaceRaised(isDark),
        border: Border.all(color: CyberpunkTheme.grid(isDark), width: 1),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          _Readout(label: _caption(context, 'CATALOG', 'المحتوى'), value: '$tracks', isDark: isDark),
          _Readout(label: _caption(context, 'RECENT', 'مؤخراً'), value: '$recentCount', isDark: isDark),
          if (!hasTrack)
            Text(
              _caption(context, 'IDLE', 'جاهز'),
              style: CyberpunkTheme.labelStyle(
                isDark: isDark,
                fontSize: 9,
                color: muted,
              ),
            )
          else
            Semantics(
              button: true,
              label: _caption(context, 'Open player', 'فتح المشغّل'),
              child: InkWell(
                onTap: () => NowPlayingJourney.open(context, entry: NowPlayingEntry.surface),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isBuffering
                            ? Icons.hourglass_empty_rounded
                            : isPlaying
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                        size: 13,
                        color: accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isBuffering
                            ? _caption(context, 'CUEING', 'تحميل')
                            : isPlaying
                                ? _caption(context, 'PLAYING', 'يعمل')
                                : _caption(context, 'PAUSED', 'متوقف'),
                        style: CyberpunkTheme.labelStyle(
                          isDark: isDark,
                          fontSize: 9,
                          letterSpacing: 1.4,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: CyberpunkTheme.labelStyle(
            isDark: isDark,
            fontSize: 8.5,
            letterSpacing: 1.4,
            color: CyberpunkTheme.mutedText(isDark),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          value,
          style: CyberpunkTheme.valueStyle(isDark: isDark, fontSize: 13),
        ),
      ],
    );
  }
}

class _NoSignalPanel extends StatelessWidget {
  const _NoSignalPanel({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return CyberpunkTheme.panel(
      isDark: isDark,
      notch: 16,
      border: CyberpunkTheme.grid(isDark),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.graphic_eq_rounded, size: 34, color: accent),
            const SizedBox(height: 10),
            Text(
              _caption(context, 'NO SIGNAL // PLAY MUSIC', 'لا توجد إشارة // شغّل الموسيقى'),
              textAlign: TextAlign.center,
              style: CyberpunkTheme.displayStyle(
                isDark: isDark,
                fontSize: 13,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _caption(BuildContext context, String english, String arabic) =>
    Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;
