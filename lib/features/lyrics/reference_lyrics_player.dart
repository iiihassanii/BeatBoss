part of 'lyrics_screen.dart';

/// Phone and tablet layouts for the two reference presets. Playback and timed
/// lyrics stay on the same services and widgets as the other presets.
class ReferenceLyricsPlayer extends StatefulWidget {
  const ReferenceLyricsPlayer({super.key});

  @override
  State<ReferenceLyricsPlayer> createState() => _ReferenceLyricsPlayerState();
}

class _ReferenceLyricsPlayerState extends State<ReferenceLyricsPlayer> {
  bool _focused = false;
  bool _showTools = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final player = context.watch<AudioPlayerService>();
    final track = player.currentTrack;
    final outline = settings.uiStyle == AppUiStyle.outlinePop;
    final ink = outline ? ReferenceTheme.ink : Colors.white;
    final artUrl = track?.displayImage ?? '';

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 590 &&
          constraints.maxWidth > constraints.maxHeight;
      final compact = constraints.maxHeight < (wide ? 365 : 660);
      final background = outline
          ? (wide ? ReferenceTheme.blush : ReferenceTheme.ice)
          : ReferenceTheme.night;
      return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (outline ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
                  .copyWith(systemNavigationBarColor: background),
          child: Material(
            color: background,
            child: Stack(fit: StackFit.expand, children: [
              if (!outline)
                RepaintBoundary(
                    child: IgnorePointer(
                  child: ClipRect(
                    child: Stack(fit: StackFit.expand, children: [
                      if (settings.playerShowBgArt && artUrl.isNotEmpty)
                        ImageFiltered(
                          imageFilter:
                              ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                          child: AppArtworkImage(
                            imageUrl: artUrl,
                            memCacheWidth: 88,
                            errorWidget: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      const DecoratedBox(
                          decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xBF172632),
                            Color(0xDE172126),
                            ReferenceTheme.night
                          ],
                          stops: [0, .52, .83],
                        ),
                      )),
                    ]),
                  ),
                )),
              SafeArea(
                minimum: EdgeInsets.symmetric(
                    horizontal: wide ? 16 : 15, vertical: 8),
                child: Column(children: [
                  _topBar(context, ink),
                  Expanded(
                      child: _focused
                          ? _lyrics(outline, compact: wide || compact)
                          : wide
                              ? _landscape(context, track, player, settings,
                                  outline, compact, ink)
                              : _portrait(context, track, player, settings,
                                  outline, compact, ink)),
                ]),
              ),
            ]),
          ));
    });
  }

  Widget _topBar(BuildContext context, Color ink) => SizedBox(
        height: 44,
        child: Stack(alignment: Alignment.center, children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 120)
                Navigator.maybePop(context);
            },
            child: SizedBox(
                width: 76,
                height: 44,
                child: Center(
                    child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: ink.withValues(alpha: .48),
                      borderRadius: BorderRadius.circular(4)),
                ))),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              color: ink,
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ),
        ]),
      );

  Widget _lyrics(bool outline, {required bool compact}) => Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 34),
            child: LyricsList(
              isDark: !outline,
              showHeader: false,
              showQuickTools: _showTools,
              referenceLayout: true,
              compactReferenceLayout: compact,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: IconButton(
              tooltip:
                  _focused ? 'Exit full-screen lyrics' : 'Full-screen lyrics',
              color: outline ? ReferenceTheme.ink : Colors.white,
              onPressed: () => setState(() => _focused = !_focused),
              icon: Icon(_focused
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded),
            ),
          ),
        ],
      );

  Widget _trackInfo(Track? track, Color ink) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(track?.title ?? 'No track playing',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: ink, fontSize: 19, fontWeight: FontWeight.w800)),
          if (track?.artist.isNotEmpty ?? false)
            Text(track!.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    TextStyle(color: ink.withValues(alpha: .72), fontSize: 14)),
        ],
      );

  Widget _portrait(
          BuildContext context,
          Track? track,
          AudioPlayerService player,
          SettingsService settings,
          bool outline,
          bool compact,
          Color ink) =>
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 0, 5, 4),
            child: Row(children: [
              SizedBox.square(
                  dimension: compact ? 47 : 56,
                  child: ReferenceCover(url: track?.displayImage ?? '')),
              const SizedBox(width: 12),
              Expanded(child: _trackInfo(track, ink)),
            ]),
          ),
          Expanded(child: _lyrics(outline, compact: compact)),
          _progress(player, outline),
          SizedBox(height: compact ? 4 : 12),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: LayoutBuilder(
                  builder: (_, box) => _transport(player, settings, outline,
                      vertical: false,
                      compact: compact,
                      availableWidth: box.maxWidth))),
          SizedBox(height: compact ? 2 : 8),
          _volume(player, outline),
          _actions(context, outline, vertical: false),
        ],
      );

  Widget _landscape(
      BuildContext context,
      Track? track,
      AudioPlayerService player,
      SettingsService settings,
      bool outline,
      bool compact,
      Color ink) {
    Widget panel(Widget child) => Container(
          margin: const EdgeInsets.only(right: 5, bottom: 5),
          padding: const EdgeInsets.all(6),
          decoration: outline
              ? ReferenceTheme.outline(
                  color: ReferenceTheme.blushCard, radius: 21, depth: 5)
              : BoxDecoration(
                  color: ReferenceTheme.nightPanel.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(21)),
          child: child,
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
          flex: 36,
          child: panel(Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                      child: Center(
                          child: AspectRatio(
                              aspectRatio: 1,
                              child: ReferenceCover(
                                  url: track?.displayImage ?? '')))),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(child: _trackInfo(track, ink)),
                    if (track != null)
                      Consumer<LocalLibraryService>(
                          builder: (context, library, _) {
                        final selected = library.isFavourite(track.id);
                        return IconButton(
                          tooltip: selected
                              ? 'Remove from liked songs'
                              : 'Add to liked songs',
                          color: ink,
                          onPressed: () => library.toggleFavourite(track,
                              addonService: context.read<AddonService>()),
                          icon: Icon(selected
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded),
                        );
                      }),
                  ]),
                  _progress(player, outline, compact: true),
                ]),
          ))),
      const SizedBox(width: 8),
      Expanded(flex: 47, child: panel(_lyrics(outline, compact: true))),
      const SizedBox(width: 8),
      panel(LayoutBuilder(
          builder: (_, rail) => _transport(player, settings, outline,
              vertical: true,
              compact: compact,
              availableHeight: rail.maxHeight))),
      SizedBox(
          width: 46,
          child: Column(children: [
            Expanded(
                child: RotatedBox(
                    quarterTurns: 3,
                    child: _volume(player, outline, vertical: true))),
            _actions(context, outline, vertical: true),
          ])),
    ]);
  }

  String _clock(Duration duration) =>
      '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _progress(AudioPlayerService player, bool outline,
      {bool compact = false}) {
    final color = outline ? ReferenceTheme.ink : ReferenceTheme.mint;
    return ValueListenableBuilder<Duration>(
      valueListenable: player.positionNotifier,
      builder: (context, position, _) {
        final duration = player.duration;
        final remaining =
            duration > position ? duration - position : Duration.zero;
        return Column(children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: outline ? 7 : 4,
              activeTrackColor: color,
              inactiveTrackColor: color.withValues(alpha: .23),
              thumbColor: color,
              thumbShape:
                  RoundSliderThumbShape(enabledThumbRadius: outline ? 2 : 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: SizedBox(
                height: compact ? 32 : 42,
                child: Slider(
                  value: player.sliderValue.toDouble().clamp(0, 1000),
                  max: 1000,
                  semanticFormatterCallback: (value) =>
                      _clock(duration * (value / 1000)),
                  onChanged: duration > Duration.zero
                      ? (value) => player.seekToSlider(value.round())
                      : null,
                )),
          ),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: DefaultTextStyle(
                style: (Theme.of(context).textTheme.bodySmall ??
                        const TextStyle())
                    .copyWith(
                        color: outline ? ReferenceTheme.ink : Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [ui.FontFeature.tabularFigures()]),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_clock(position)),
                      Text('-${_clock(remaining)}')
                    ]),
              )),
        ]);
      },
    );
  }

  Widget _volume(AudioPlayerService player, bool outline,
      {bool vertical = false}) {
    final color = outline ? ReferenceTheme.ink : Colors.white70;
    Widget volumeIcon(IconData icon) => RotatedBox(
        quarterTurns: vertical ? 1 : 0,
        child: Icon(icon, size: 16, color: color));
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          volumeIcon(Icons.volume_down_rounded),
          Expanded(
              child: SliderTheme(
            data: const SliderThemeData(
              trackHeight: 3,
              activeTrackColor: Colors.white,
              inactiveTrackColor: Colors.black26,
              thumbColor: Colors.white,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 4),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
                value: player.volume.clamp(0, 1),
                semanticFormatterCallback: (value) =>
                    'Volume ${(value * 100).round()}%',
                onChanged: (value) => player.setVolume(value)),
          )),
          volumeIcon(Icons.volume_up_rounded),
        ]));
  }

  Widget _transport(
      AudioPlayerService player, SettingsService settings, bool outline,
      {required bool vertical,
      required bool compact,
      double availableWidth = 340,
      double availableHeight = 320}) {
    final unit = vertical
        ? ((availableHeight - 15) / 5).clamp(34.0, 48.0)
        : (availableWidth / 6.65).clamp(44.0, 53.0);
    final height = vertical ? unit : (compact ? 46.0 : 56.0);
    final podcast = player.isPodcastPlaying;
    final backIcon = switch (settings.podcastBackwardSeconds) {
      5 => Icons.replay_5,
      30 => Icons.replay_30,
      _ => Icons.replay_10,
    };
    final forwardIcon = switch (settings.podcastForwardSeconds) {
      5 => Icons.forward_5,
      10 => Icons.forward_10,
      _ => Icons.forward_30,
    };
    Widget button(IconData icon, String label, VoidCallback action,
            {bool selected = false, bool main = false}) =>
        ReferenceIconButton(
            icon: icon,
            label: label,
            onPressed: action,
            outline: outline,
            primary: main,
            selected: selected,
            busy: main && player.isBuffering,
            width: unit + (main && !vertical ? 15 : 0),
            height: height + (main ? (compact ? 2 : 7) : 0));
    return Flex(
        direction: vertical ? Axis.vertical : Axis.horizontal,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          button(Icons.shuffle_rounded, 'Shuffle', player.toggleShuffle,
              selected: player.shuffleEnabled),
          button(
              podcast ? backIcon : Icons.skip_previous_rounded,
              podcast
                  ? 'Skip back ${settings.podcastBackwardSeconds}s'
                  : 'Previous',
              podcast
                  ? () => player.skipBackward(
                      Duration(seconds: settings.podcastBackwardSeconds))
                  : player.previousTrack),
          button(
              player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              player.isPlaying ? 'Pause' : 'Play',
              player.togglePlayPause,
              main: true),
          button(
              podcast ? forwardIcon : Icons.skip_next_rounded,
              podcast
                  ? 'Skip forward ${settings.podcastForwardSeconds}s'
                  : 'Next',
              podcast
                  ? () => player.skipForward(
                      Duration(seconds: settings.podcastForwardSeconds))
                  : player.nextTrack),
          button(
              player.loopMode == LoopMode.one
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
              'Repeat',
              player.toggleLoop,
              selected: player.loopMode != LoopMode.off),
        ]);
  }

  Widget _actions(BuildContext context, bool outline,
      {required bool vertical}) {
    final ink = outline ? ReferenceTheme.ink : Colors.white70;
    return Container(
      decoration: !outline && !vertical
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              color: ReferenceTheme.nightPanel)
          : null,
      child: Flex(
          direction: vertical ? Axis.vertical : Axis.horizontal,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
                tooltip: 'Lyrics tools',
                color: ink,
                isSelected: _showTools,
                selectedIcon: const Icon(Icons.lyrics_rounded),
                icon: const Icon(Icons.lyrics_outlined),
                onPressed: () => setState(() => _showTools = !_showTools)),
            IconButton(
                tooltip: 'Headphone settings',
                color: ink,
                icon: const Icon(Icons.headphones_rounded),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const HrirSettingsPage()))),
            IconButton(
                tooltip: AppStrings.of(context).queue,
                color: ink,
                icon: const Icon(Icons.queue_music_rounded),
                onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const QueueScreen())),
          ]),
    );
  }
}
