import 'widgets/home_order.dart';
import '../downloads/downloads_screen.dart';
import '../../core/models/home_layout.dart';
import '../../core/services/local_library_service.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/theme/liquid_theme.dart';
import 'widgets/home_feature.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../core/recommendations/recommendation_service.dart';
import '../../core/services/addon_service.dart';
import '../../core/services/history_service.dart';
import '../../core/services/last_fm_service.dart';
import '../../core/services/listenbrainz_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import 'home_controller.dart';
import 'styles/amoled_home.dart';
import 'styles/aurora_home.dart';
import 'styles/cyberpunk_home.dart';
import 'styles/liquid_home.dart';
import 'styles/monochrome_home.dart';
import 'styles/monolith_home.dart';
import 'styles/mornye_home.dart';
import 'styles/retro_analog_home.dart';
import 'styles/soft_3d_home.dart';
import 'styles/soft_touch_home.dart';
import 'widgets/home_header.dart';
import 'widgets/home_sections.dart';
import 'widgets/home_playlists.dart';
import 'widgets/shelf_cards.dart';

const _gap = SizedBox(height: 28);

/// Home: quick picks, personal mixes and shelves of recommendations, all
/// shown from the cache first and refreshed in the background.
class HomeScreen extends StatefulWidget {
  final Function(int)? onNavigate;

  const HomeScreen({super.key, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  late final HomeController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = HomeController(
      recs: context.read<RecommendationService>(),
      settings: context.read<SettingsService>(),
      lastFm: context.read<LastFmService>(),
      listenBrainz: context.read<ListenBrainzService>(),
      addons: context.read<AddonService>(),
      history: context.read<HistoryService>(),
    );
    // Show cached shelves right away; the refresh runs after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.start();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int tab) => widget.onNavigate?.call(tab);

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final history = context.watch<HistoryService>();
    context.watch<LastFmService>();
    context.watch<ListenBrainzService>();
    final recent = history.recentlyPlayed.take(10).toList();
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);

    final layout = context.select<SettingsService, HomeLayout>((s) => s.homeLayout);
    if (layout != HomeLayout.theme) {
      final order = HomeOrder.read(layout,
          context.select<SettingsService, String>((s) => s.homeSections));
      final dashboard = layout == HomeLayout.dashboard;
      final count = dashboard ? context.watch<LocalLibraryService>().getLibraries().length : 0;
      final downloaded = dashboard
          ? context.watch<SettingsService>().getAvailableDownloadedTracks().length : 0;
      final c = _controller;
      final gap = SizedBox(height: layout == HomeLayout.compact ? 14 : 26);
      final picks = QuickPicksSection(controller: c, recent: recent);
      final feature = HomeFeature(
        layout: layout, tracks: recent, playlists: count, downloads: downloaded,
        openTrack: (i) => context.read<AudioPlayerService>().playAll(recent, startIndex: i),
        openTab: _goTo,
        openDownloads: () => DownloadsScreen.openAll(context),
      );
      return RefreshIndicator(
        onRefresh: () => c.refresh(force: true),
        child: ListenableBuilder(listenable: c, builder: (context, _) => SilkyScroll(
          builder: (context, controller, physics, _) => ListView(
            key: PageStorageKey('home-${uiStyle.storageId}-${layout.id}'),
            controller: controller, physics: AlwaysScrollableScrollPhysics(parent: physics),
            padding: EdgeInsets.fromLTRB(layout == HomeLayout.immersive ? 12 : 20,
              16, layout == HomeLayout.immersive ? 12 : 20,
              uiStyle == AppUiStyle.liquid
                  ? LiquidGlassTheme.scrollBottomClearance(context, base: 32) : 32),
            children: [
              feature,
              ...order.render({
                HomeBlock.picks: Column(children: [gap, picks]),
                HomeBlock.playlists: const HomePlaylistsSection(),
                HomeBlock.downloads: const HomeOfflineSection(),
                if (c.sourceEnabled) ...{
                  HomeBlock.mixes: Column(children: [gap, MadeForYouSection(controller: c)]),
                  HomeBlock.related: Column(children: [
                    for (final shelf in c.because) ...[
                      gap, TrackShelfSection(shelf: shelf, loading: false),
                    ],
                    if (c.fans case final fans? when !fans.isEmpty) ...[
                      gap, FansSection(shelf: fans, artist: c.fansArtist),
                    ],
                  ]),
                  HomeBlock.charts: Column(children: [gap, ChartsSection(controller: c)]),
                },
                if (recent.length > 1)
                  HomeBlock.recent: Column(children: [gap, RecentlyPlayedSection(recent: recent)]),
                HomeBlock.catalog: AddonCatalogSection(controller: c),
                HomeBlock.tags: TagSections(controller: c),
              }),
              if (!c.hasAnyContent && recent.isEmpty && !c.loading)
                _EmptyState(sourceEnabled: c.sourceEnabled),
            ],
          ),
        )),
      );
    }

    if (uiStyle == AppUiStyle.aurora) {
      return AuroraHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.mornye) {
      return MornyeHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.monolith) {
      return MonolithHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.liquid) {
      return LiquidHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.retroAnalog) {
      return RetroAnalogHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      return CyberpunkHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.amoledBlack) {
      return AmoledHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.monochrome) {
      return MonochromeHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.softTouch) {
      return SoftTouchHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.soft3d) {
      return Soft3DHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }

    return RefreshIndicator(
      onRefresh: () => _controller.refresh(force: true),
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          final loggedOut = !c.personal;

          return SilkyScroll(
            builder: (context, controller, physics, _) => CustomScrollView(
              controller: controller,
              cacheExtent: 350,
              physics: AlwaysScrollableScrollPhysics(parent: physics),
              slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const HomeHeader(),
                    const SizedBox(height: 24),
                    if (uiStyle == AppUiStyle.nightGlow && recent.isNotEmpty) ...[
                      RecentlyPlayedSection(recent: recent),
                      _gap,
                    ],
                    QuickPicksSection(controller: c, recent: recent),
                    if (uiStyle == AppUiStyle.outlinePop)
                      const HomeOfflineSection(),
                    const HomePlaylistsSection(),
                    if (c.sourceEnabled) ...[
                      _gap,
                      if (loggedOut) ...[
                        ChartsSection(controller: c),
                        _gap,
                      ],
                      MadeForYouSection(controller: c),
                      _gap,
                      for (final shelf in c.because) ...[
                        TrackShelfSection(shelf: shelf, loading: false),
                        _gap,
                      ],
                      if (c.fans case final fans? when !fans.isEmpty) ...[
                        FansSection(shelf: fans, artist: c.fansArtist),
                        _gap,
                      ],
                    ],
                    if (uiStyle != AppUiStyle.nightGlow && recent.isNotEmpty) ...[
                      RecentlyPlayedSection(recent: recent),
                      _gap,
                    ],
                    AddonCatalogSection(controller: c),
                    if (c.sourceEnabled && !loggedOut)
                      ChartsSection(controller: c),
                    TagSections(controller: c),
                    if (!c.hasAnyContent && recent.isEmpty && !c.loading)
                      _EmptyState(sourceEnabled: c.sourceEnabled),
                    if (uiStyle != AppUiStyle.outlinePop)
                      const HomeOfflineSection(),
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

class _EmptyState extends StatelessWidget {
  final bool sourceEnabled;
  const _EmptyState({required this.sourceEnabled});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          Icon(Icons.music_note, size: 80, color: muted.withValues(alpha: 0.5)),
          const SizedBox(height: 20),
          Text('Start playing music!',
              style: TextStyle(color: muted, fontSize: 18)),
          if (!kIsWeb && !sourceEnabled) ...[
            const SizedBox(height: 8),
            Text('Recommendations are turned off in Settings.',
                style: TextStyle(color: muted)),
          ],
        ],
      ),
    );
  }
}
