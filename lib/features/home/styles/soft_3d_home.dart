import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:silky_scroll/silky_scroll.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/local_library_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/soft_3d_theme.dart';
import '../../../core/theme/soft_controls.dart';
import '../../downloads/downloads_screen.dart';
import '../../shared/universal_image.dart';
import '../home_controller.dart';
import '../widgets/home_order.dart';
import '../widgets/home_playlists.dart';
import '../widgets/home_sections.dart';
import '../widgets/shelf_cards.dart';

/// Soft 3D Home: bento composition.
///
/// Everything sits on the canvas as a raised tile with a real bevel. Tiles
/// that do something press in; tiles that only hold content stay flat-topped.
/// The grid is two columns of equal width, so long Arabic and English names
/// wrap instead of squeezing a neighbour.
class Soft3DHomeView extends StatelessWidget {
  final HomeController controller;
  final List<Track> recent;
  final ValueChanged<int>? onNavigate;

  const Soft3DHomeView({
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
    final libraries = context.watch<LocalLibraryService>().getLibraries().length;
    final downloads =
        context.watch<SettingsService>().getAvailableDownloadedTracks().length;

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
                    18,
                    (topInset > 14 ? topInset : 14) + 6,
                    18,
                    40,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'BEATBOSS',
                                  style: Soft3DTheme.eyebrowStyle(
                                    isDark: isDark,
                                    color: Soft3DTheme.accentText(
                                        isDark, accent),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  s.home,
                                  style: Soft3DTheme.displayStyle(
                                      isDark: isDark, fontSize: 30),
                                ),
                              ],
                            ),
                          ),
                          _Soft3DSquareAction(
                            icon: Icons.search_rounded,
                            isDark: isDark,
                            accent: accent,
                            label: s.search,
                            onTap: () => onNavigate?.call(3),
                          ),
                          const SizedBox(width: 10),
                          _Soft3DSquareAction(
                            icon: Icons.library_music_outlined,
                            isDark: isDark,
                            accent: accent,
                            label: s.library,
                            onTap: () => onNavigate?.call(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (recent.isNotEmpty)
                        _ContinueTile(
                          track: recent.first,
                          recent: recent,
                          isDark: isDark,
                          accent: accent,
                        ),
                      const SizedBox(height: 12),
                      // IntrinsicHeight bounds the row so the two tiles can
                      // share one height inside the scrolling Home list.
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _CountTile(
                                icon: Icons.library_add_outlined,
                                label: s.library,
                                value: '$libraries',
                                isDark: isDark,
                                accent: accent,
                                onTap: () => onNavigate?.call(1),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _CountTile(
                                icon: Icons.download_outlined,
                                label: s.downloads,
                                value: '$downloads',
                                isDark: isDark,
                                accent: accent,
                                onTap: () => DownloadsScreen.openAll(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      HomeOrderedSections(
                        spacing: 14,
                        sections: {
                          HomeBlock.picks: _RaisedPanel(
                            isDark: isDark,
                            label: s.quickPicks,
                            child: QuickPicksSection(
                              controller: c,
                              recent: recent,
                            ),
                          ),
                          HomeBlock.playlists: _RaisedPanel(
                            isDark: isDark,
                            label: s.playlists,
                            child: const HomePlaylistsSection(),
                          ),
                          if (c.sourceEnabled)
                            HomeBlock.charts: _RaisedPanel(
                              isDark: isDark,
                              label: s.localizeShelfTitle('Top charts'),
                              child: ChartsSection(controller: c),
                            ),
                          if (c.sourceEnabled)
                            HomeBlock.mixes: _RaisedPanel(
                              isDark: isDark,
                              label: s.madeForYou,
                              child: MadeForYouSection(controller: c),
                            ),
                          if (c.sourceEnabled)
                            HomeBlock.related: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < c.because.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 14),
                                  TrackShelfSection(
                                      shelf: c.because[i], loading: false),
                                ],
                                if (c.fans case final fans?
                                    when !fans.isEmpty) ...[
                                  if (c.because.isNotEmpty)
                                    const SizedBox(height: 14),
                                  FansSection(
                                      shelf: fans, artist: c.fansArtist),
                                ],
                              ],
                            ),
                          if (recent.isNotEmpty)
                            HomeBlock.recent: _RaisedPanel(
                              isDark: isDark,
                              label: s.recentlyPlayed,
                              child: RecentlyPlayedSection(recent: recent),
                            ),
                          HomeBlock.catalog:
                              AddonCatalogSection(controller: c),
                          HomeBlock.tags: TagSections(controller: c),
                          HomeBlock.downloads: const HomeOfflineSection(),
                        },
                      ),
                      if (!c.hasAnyContent && recent.isEmpty && !c.loading) ...[
                        const SizedBox(height: 14),
                        _Soft3DEmpty(isDark: isDark, accent: accent),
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

class _Soft3DSquareAction extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  const _Soft3DSquareAction({
    required this.icon,
    required this.isDark,
    required this.accent,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    return SoftPressable(
      style: Soft3DTheme.pressStyle(
        isDark: isDark,
        accent: accent,
        cornerRadius: 14,
      ),
      onTap: onTap,
      semanticLabel: label,
      minTarget: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Icon(icon, size: 20, color: p.ink),
    );
  }
}

/// The one pressed-in play control on the page: a raised disc that collapses
/// while held.
class _Soft3DPlayButton extends StatelessWidget {
  final bool isDark;
  final Color accent;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onTap;
  final String label;
  final double size;

  const _Soft3DPlayButton({
    required this.isDark,
    required this.accent,
    required this.isPlaying,
    required this.isBuffering,
    required this.onTap,
    required this.label,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final onAccent = SoftContrast.on(accent);
    return SoftPressable(
      style: Soft3DTheme.pressStyle(
        isDark: isDark,
        accent: accent,
        cornerRadius: size / 2,
        fill: accent,
      ),
      onTap: onTap,
      semanticLabel: label,
      minTarget: size,
      alignment: Alignment.center,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: isBuffering
              ? SizedBox(
                  width: size * .38,
                  height: size * .38,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: onAccent,
                  ),
                )
              : Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: size * .56,
                  color: onAccent,
                ),
        ),
      ),
    );
  }
}

class _ContinueTile extends StatelessWidget {
  final Track track;
  final List<Track> recent;
  final bool isDark;
  final Color accent;

  const _ContinueTile({
    required this.track,
    required this.recent,
    required this.isDark,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();
    final playing = context.select<AudioPlayerService, bool>(
      (value) => value.currentTrack?.id == track.id && value.isPlaying,
    );
    final buffering = context.select<AudioPlayerService, bool>(
      (value) => value.currentTrack?.id == track.id && value.isBuffering,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(Soft3DTheme.cardRadius),
        border: Border.all(color: p.separator),
        boxShadow: Soft3DTheme.raisedShadow(isDark, depth: 6),
      ),
      child: Row(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: p.sunken,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.separator),
            ),
            clipBehavior: Clip.antiAlias,
            child: track.displayImage.isEmpty
                ? Icon(Icons.music_note_rounded, color: p.secondary)
                : AppArtworkImage(
                    imageUrl: track.displayImage,
                    fit: BoxFit.cover,
                    width: 78,
                    height: 78,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.recentlyPlayed,
                  style: Soft3DTheme.eyebrowStyle(isDark: isDark),
                ),
                const SizedBox(height: 5),
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Soft3DTheme.titleStyle(isDark: isDark, fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Soft3DTheme.bodyStyle(
                    isDark: isDark,
                    fontSize: 13,
                    color: p.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _Soft3DPlayButton(
            isDark: isDark,
            accent: accent,
            isPlaying: playing,
            isBuffering: buffering,
            label: playing ? s.pauseLabel : s.playLabel,
            size: 54,
            onTap: () {
              if (playing || buffering) {
                player.togglePlayPause();
              } else {
                player.playAll(recent);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  const _CountTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    return SoftPressable(
      style: Soft3DTheme.pressStyle(isDark: isDark, accent: accent),
      onTap: onTap,
      semanticLabel: '$label $value',
      minTarget: 84,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Soft3DTheme.accentText(isDark, accent),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Soft3DTheme.displayStyle(isDark: isDark, fontSize: 22),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Soft3DTheme.bodyStyle(
              isDark: isDark,
              fontSize: 12.5,
              color: p.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A static raised panel: content only, so it never pretends to be pressable.
class _RaisedPanel extends StatelessWidget {
  final bool isDark;
  final String label;
  final Widget child;

  const _RaisedPanel({
    required this.isDark,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(Soft3DTheme.cardRadius),
        border: Border.all(color: p.separator),
        boxShadow: Soft3DTheme.raisedShadow(isDark, depth: 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: 10),
            child: Text(label, style: Soft3DTheme.eyebrowStyle(isDark: isDark)),
          ),
          child,
        ],
      ),
    );
  }
}

class _Soft3DEmpty extends StatelessWidget {
  final bool isDark;
  final Color accent;

  const _Soft3DEmpty({required this.isDark, required this.accent});

  @override
  Widget build(BuildContext context) {
    final p = Soft3DTheme.palette(isDark);
    final s = AppStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(Soft3DTheme.cardRadius),
        border: Border.all(color: p.separator),
        boxShadow: Soft3DTheme.raisedShadow(isDark, depth: 3),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.sunken,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.control),
            ),
            child: Icon(
              Icons.queue_music_rounded,
              color: Soft3DTheme.accentText(isDark, accent),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.quickPicks,
            textAlign: TextAlign.center,
            style: Soft3DTheme.titleStyle(isDark: isDark, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            s.discover,
            textAlign: TextAlign.center,
            style: Soft3DTheme.bodyStyle(
              isDark: isDark,
              fontSize: 13,
              color: p.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
