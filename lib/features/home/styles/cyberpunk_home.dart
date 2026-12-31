import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/theme/cyberpunk_theme.dart';
import '../../player/styles/cyberpunk_players.dart';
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
                      HomeBlockSlot(block: HomeBlock.picks, child: QuickPicksSection(controller: c, recent: recent)),
                      HomeBlockSlot(block: HomeBlock.playlists, child: HomePlaylistsSection()),
                      if (c.sourceEnabled) ...[
                        _cyberGap,
                        if (loggedOut) ...[
                          HomeBlockSlot(block: HomeBlock.charts, child: ChartsSection(controller: c)),
                          _cyberGap,
                        ],
                        HomeBlockSlot(block: HomeBlock.mixes, child: MadeForYouSection(controller: c)),
                        _cyberGap,
                        for (final shelf in c.because) ...[
                          HomeBlockSlot(block: HomeBlock.related, child: TrackShelfSection(shelf: shelf, loading: false)),
                          _cyberGap,
                        ],
                        if (c.fans case final fans? when !fans.isEmpty) ...[
                          HomeBlockSlot(block: HomeBlock.related, child: FansSection(shelf: fans, artist: c.fansArtist)),
                          _cyberGap,
                        ],
                      ],
                      HomeBlockSlot(block: HomeBlock.recent, child: RecentlyPlayedSection(recent: recent)),
                      if (recent.isNotEmpty) _cyberGap,
                      HomeBlockSlot(block: HomeBlock.catalog, child: AddonCatalogSection(controller: c)),
                      if (c.sourceEnabled && !loggedOut) ...[
                        HomeBlockSlot(block: HomeBlock.charts, child: ChartsSection(controller: c)),
                        _cyberGap,
                      ],
                      HomeBlockSlot(block: HomeBlock.tags, child: TagSections(controller: c)),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading) ...[
                        const SizedBox(height: 24),
                        _NoSignalPanel(isDark: isDark),
                      ],
                      const SizedBox(height: 20),
                      Container(height: 1, color: grid),
                      const SizedBox(height: 16),
                      const HomeBlockSlot(block: HomeBlock.downloads, child: HomeOfflineSection()),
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
                'BEATBOSS // SYSTEM',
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
          label: 'Search',
          onTap: onNavigate == null ? null : () => onNavigate!.call(3),
        ),
        const SizedBox(width: 6),
        _PanelKey(
          isDark: isDark,
          icon: Icons.library_music_outlined,
          label: 'Library',
          onTap: onNavigate == null ? null : () => onNavigate!.call(1),
        ),
        const SizedBox(width: 6),
        _PanelKey(
          isDark: isDark,
          icon: Icons.tune_rounded,
          label: 'Settings',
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
          width: 40,
          height: 40,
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
      child: Row(
        children: [
          _Readout(label: 'CATALOG', value: '$tracks', isDark: isDark),
          const SizedBox(width: 18),
          _Readout(label: 'RECENT', value: '$recentCount', isDark: isDark),
          const Spacer(),
          if (!hasTrack)
            Text(
              'IDLE',
              style: CyberpunkTheme.labelStyle(
                isDark: isDark,
                fontSize: 9,
                color: muted,
              ),
            )
          else
            GestureDetector(
              onTap: () => showCyberpunkExpandedPlayer(context),
              child: Row(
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
                        ? 'CUEING'
                        : isPlaying
                            ? 'PLAYING'
                            : 'PAUSED',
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
              'NO SIGNAL // PLAY MUSIC',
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
