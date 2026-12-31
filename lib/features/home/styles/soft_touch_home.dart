import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/soft_controls.dart';
import '../../../core/theme/soft_touch_theme.dart';
import '../../shared/universal_image.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

/// Soft Touch Home: editorial composition.
///
/// One large cover story at the top, then generous single-column sections
/// separated by whitespace rather than dividers. Warm panels, calm headings
/// and muted accent labels; nothing competes with the artwork.
class SoftTouchHomeView extends StatelessWidget {
  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  const SoftTouchHomeView({
    super.key,
    required this.controller,
    required this.recent,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.select<SettingsService, bool>((s) => s.isDarkMode);
    final accent = Theme.of(context).colorScheme.primary;
    final s = AppStrings.of(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return RefreshIndicator(
      onRefresh: () => controller.refresh(force: true),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final c = controller;
          final loggedOut = !c.personal;

          return SilkyScroll(
            builder: (context, scrollController, physics, _) =>
                CustomScrollView(
              controller: scrollController,
              cacheExtent: 350,
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    (topInset > 14 ? topInset : 16) + 8,
                    24,
                    40,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _SoftTouchHeader(isDark: isDark, onNavigate: onNavigate),
                      if (recent.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _CoverStory(
                          track: recent.first,
                          recent: recent,
                          isDark: isDark,
                          accent: accent,
                        ),
                        // The cover story ends on a full-width button; without
                        // this the next section's label sits under its shadow.
                        const SizedBox(height: 26),
                      ],
                      HomeOrderedSections(
                        spacing: SoftTouchTheme.sectionGap,
                        sections: {
                          HomeBlock.picks: _Section(
                            eyebrow: s.quickPicks,
                            child: QuickPicksSection(
                              controller: c,
                              recent: recent,
                            ),
                          ),
                          HomeBlock.playlists: const HomePlaylistsSection(),
                          if (c.sourceEnabled)
                            HomeBlock.charts: _Section(
                              eyebrow: s.localizeShelfTitle('Top charts'),
                              child: ChartsSection(controller: c),
                            ),
                          if (c.sourceEnabled)
                            HomeBlock.mixes: _Section(
                              eyebrow: s.madeForYou,
                              child: MadeForYouSection(controller: c),
                            ),
                          if (c.sourceEnabled)
                            HomeBlock.related: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < c.because.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(
                                        height: SoftTouchTheme.sectionGap),
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty)
                                    const SizedBox(
                                        height: SoftTouchTheme.sectionGap),
                                  FansSection(
                                      shelf: fans, artist: c.fansArtist),
                                ],
                              ],
                            ),
                          if (recent.isNotEmpty)
                            HomeBlock.recent: _Section(
                              eyebrow: s.recentlyPlayed,
                              child: RecentlyPlayedSection(recent: recent),
                            ),
                          HomeBlock.catalog:
                              AddonCatalogSection(controller: c),
                          HomeBlock.tags: TagSections(controller: c),
                          HomeBlock.downloads: const HomeOfflineSection(),
                        },
                      ),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading) ...[
                        const SizedBox(height: 10),
                        _SoftTouchEmpty(isDark: isDark, accent: accent),
                      ],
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

class _SoftTouchHeader extends StatelessWidget {
  final bool isDark;
  final ValueChanged<int>? onNavigate;

  const _SoftTouchHeader({required this.isDark, this.onNavigate});

  String _greeting(AppStrings s) {
    final hour = DateTime.now().hour;
    if (hour < 12) return s.goodMorning;
    if (hour < 18) return s.goodAfternoon;
    return s.goodEvening;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'BEATBOSS',
              style: SoftTouchTheme.eyebrowStyle(
                isDark: isDark,
                color: SoftTouchTheme.accentText(isDark, accent),
              ),
            ),
            const Spacer(),
            _SoftRoundAction(
              icon: Icons.search_rounded,
              isDark: isDark,
              accent: accent,
              label: s.search,
              onTap: () => onNavigate?.call(3),
            ),
            const SizedBox(width: 10),
            _SoftRoundAction(
              icon: Icons.library_music_outlined,
              isDark: isDark,
              accent: accent,
              label: s.library,
              onTap: () => onNavigate?.call(1),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          _greeting(s),
          style: SoftTouchTheme.displayStyle(isDark: isDark, fontSize: 32),
        ),
      ],
    );
  }
}

class _SoftRoundAction extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  const _SoftRoundAction({
    required this.icon,
    required this.isDark,
    required this.accent,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(isDark);
    final style = SoftTouchTheme.pressStyle(
      isDark: isDark,
      accent: accent,
      cornerRadius: SoftTouchTheme.pillRadius,
      fill: p.raised,
    );
    return SoftPressable(
      style: style,
      onTap: onTap,
      semanticLabel: label,
      minTarget: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(11),
      child: Icon(icon, size: 20, color: p.ink),
    );
  }
}

/// Editorial cover story: the most recent track at full width with a single
/// clear play action.
class _CoverStory extends StatelessWidget {
  final Track track;
  final List<Track> recent;
  final bool isDark;
  final Color accent;

  const _CoverStory({
    required this.track,
    required this.recent,
    required this.isDark,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(isDark);
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();
    final artSize = MediaQuery.sizeOf(context).width - 48;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SoftTouchTheme.cardRadius),
            border: Border.all(color: p.separator),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .38 : .08),
                blurRadius: 30,
                spreadRadius: -6,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 1,
            child: track.displayImage.isEmpty
                ? Container(
                    color: p.sunken,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.music_note_rounded,
                      size: artSize * .22,
                      color: p.secondary,
                    ),
                  )
                : AppArtworkImage(
                    imageUrl: track.displayImage,
                    fit: BoxFit.cover,
                    width: artSize,
                    height: artSize,
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          s.recentlyPlayed,
          style: SoftTouchTheme.eyebrowStyle(isDark: isDark),
        ),
        const SizedBox(height: 8),
        Text(
          track.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: SoftTouchTheme.titleStyle(
            isDark: isDark,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SoftTouchTheme.bodyStyle(
            isDark: isDark,
            fontSize: 15,
            color: p.secondary,
          ),
        ),
        const SizedBox(height: 16),
        SoftPressable(
          style: SoftTouchTheme.pressStyle(
            isDark: isDark,
            accent: accent,
            cornerRadius: SoftTouchTheme.pillRadius,
            fill: accent,
          ),
          onTap: () => player.playAll(recent),
          semanticLabel: '${s.playAll} ${track.title}',
          minTarget: 48,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_arrow_rounded,
                size: 22,
                color: SoftContrast.on(accent),
              ),
              const SizedBox(width: 8),
              Text(
                s.playAll,
                style: SoftTouchTheme.titleStyle(
                  isDark: isDark,
                  fontSize: 15.5,
                  color: SoftContrast.on(accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String eyebrow;
  final Widget child;

  const _Section({required this.eyebrow, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: SoftTouchTheme.eyebrowStyle(isDark: isDark)),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

class _SoftTouchEmpty extends StatelessWidget {
  final bool isDark;
  final Color accent;

  const _SoftTouchEmpty({required this.isDark, required this.accent});

  @override
  Widget build(BuildContext context) {
    final p = SoftTouchTheme.palette(isDark);
    final s = AppStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(SoftTouchTheme.cardRadius),
        border: Border.all(color: p.separator),
      ),
      child: Column(
        children: [
          Icon(
            Icons.album_rounded,
            size: 40,
            color: SoftTouchTheme.accentText(isDark, accent),
          ),
          const SizedBox(height: 16),
          Text(
            s.quickPicks,
            textAlign: TextAlign.center,
            style: SoftTouchTheme.titleStyle(isDark: isDark, fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            s.discover,
            textAlign: TextAlign.center,
            style: SoftTouchTheme.bodyStyle(
              isDark: isDark,
              fontSize: 14,
              color: p.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
