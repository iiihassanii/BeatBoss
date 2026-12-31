import 'package:flutter/material.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/monolith_theme.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_sections.dart';
import '../widgets/home_playlists.dart';
import '../widgets/shelf_cards.dart';

const _monolithGap = SizedBox(height: 26);

/// NullBeat Monolith Home: pure OLED black (#000000), 0px brutalist corners,
/// 1px #2A2A2A structural borders, uppercase display headers, and all
/// BeatBoss horizontal card shelves & recommendation categories.
class MonolithHomeView extends StatelessWidget {
  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  const MonolithHomeView({
    super.key,
    required this.controller,
    required this.recent,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final s = AppStrings.of(context);
    final borderCol = MonolithTheme.border(isDark);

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
                    20,
                    MediaQuery.paddingOf(context).top > 14
                        ? MediaQuery.paddingOf(context).top + 6
                        : 16,
                    20,
                    32,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Monolith Header
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.home.toUpperCase(),
                                  style: MonolithTheme.displayStyle(
                                    isDark: isDark,
                                    fontSize: 30,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MonolithHeaderBtn(
                                icon: Icons.search,
                                borderCol: borderCol,
                                isDark: isDark,
                                onTap: () => onNavigate?.call(3),
                              ),
                              const SizedBox(width: 6),
                              _MonolithHeaderBtn(
                                icon: Icons.library_music_outlined,
                                borderCol: borderCol,
                                isDark: isDark,
                                onTap: () => onNavigate?.call(1),
                              ),
                              const SizedBox(width: 6),
                              _MonolithHeaderBtn(
                                icon: Icons.tune,
                                borderCol: borderCol,
                                isDark: isDark,
                                onTap: () => onNavigate?.call(2),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      HomeOrderedSections(
                        spacing: 26,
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
                                  if (i > 0) _monolithGap,
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty) _monolithGap,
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
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: MonolithTheme.cardBackground(isDark),
                              border: Border.all(color: borderCol, width: 1),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.graphic_eq,
                                    size: 48, color: scheme.primary),
                                const SizedBox(height: 14),
                                Text(
                                  'NO SIGNAL // PLAY MUSIC',
                                  style: MonolithTheme.displayStyle(
                                    isDark: isDark,
                                    fontSize: 16,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

class _MonolithHeaderBtn extends StatelessWidget {
  final IconData icon;
  final Color borderCol;
  final bool isDark;
  final VoidCallback onTap;

  const _MonolithHeaderBtn({
    required this.icon,
    required this.borderCol,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: MonolithTheme.cardBackground(isDark),
          border: Border.all(color: borderCol, width: 1),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isDark ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
