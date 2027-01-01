import '../player/widgets/focus_panel.dart';
import '../player/styles/design_player.dart';
import '../player/widgets/player_sleeve.dart';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../core/models/player_design.dart';
import '../../core/models/models.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/liquid_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/beatboss_haptics.dart';
import '../player/widgets/reflect_appearance.dart';
import '../shared/beatboss_motion.dart';
import 'settings_track_preview.dart';
import 'vinyl_design_preview.dart';

const ice = Color(0xff9fcef9);
const muted = Color(0xffb6c3d4);
const navy = Color(0xff0a0d16);
const playerDesignNames = ['Classic Square', 'Current', 'Reflect', 'Vinyl', 'Minimal', 'Cassette', 'Visualizer', 'Lyrics Focus'];
const _descriptions = [
  'Square cover, clean backdrop.',
  'Edge-to-edge art with the BeatBoss fade.',
  'Blurred cover colors behind the controls.',
  'A spinning record with album art and a moving tonearm.',
  'A smaller framed cover with space around the controls.',
  'A tape with your artwork and reels that turn during playback.',
  'Your visualizer reacts to the music during playback.',
  'Follow the words and tap a timed line to jump to it.',
];

class PlayerDesignDemoCover extends CustomPainter {
  const PlayerDesignDemoCover();
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomRight,
              colors: [
                Color(0xff111d43),
                Color(0xff21295b),
                Color(0xff73465d),
                Color(0xffee967b)
              ],
              stops: [
                0,
                .34,
                .70,
                1
              ]).createShader(rect));
    final random = math.Random(1966);
    for (var i = 0; i < 230; i++) {
      canvas.drawCircle(
          Offset(random.nextDouble() * s.width,
              random.nextDouble() * s.height * .72),
          (.1 + random.nextDouble() * .7) * s.width / 350,
          Paint()
            ..color = const Color(0xffd9ecff)
                .withValues(alpha: random.nextDouble() * .6));
    }
    final moon = Offset(s.width * .58, s.height * .43),
        r = math.min(s.width, s.height) * .245;
    canvas.drawCircle(
        moon,
        r * 1.58,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x81FFA789), Color(0x00FFA789)])
              .createShader(Rect.fromCircle(center: moon, radius: r * 1.58)));
    canvas.drawCircle(
        moon,
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomRight,
              colors: [
                Color(0xfffbc897),
                Color(0xffeab094),
                Color(0xffaf667a)
              ]).createShader(Rect.fromCircle(center: moon, radius: r)));
    for (var i = 0; i < 16; i++) {
      final q = i * s.height * .012;
      final p = Path()
        ..moveTo(0, s.height * .62 + q)
        ..cubicTo(s.width * .24, s.height * .77 + q, s.width * .69,
            s.height * .58 + q, s.width, s.height * .64 + q);
      canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (i == 0 ? 1.5 : .68) * s.width / 350
            ..color =
                const Color(0xffb4ddf1).withValues(alpha: .62 - i * .028));
    }
    final silhouette = Path()
      ..moveTo(0, s.height * .84)
      ..lineTo(s.width * .13, s.height * .798)
      ..lineTo(s.width * .22, s.height * .812)
      ..lineTo(s.width * .38, s.height * .768)
      ..lineTo(s.width * .47, s.height * .793)
      ..lineTo(s.width * .56, s.height * .77)
      ..lineTo(s.width * .71, s.height * .827)
      ..lineTo(s.width * .81, s.height * .798)
      ..lineTo(s.width, s.height * .833)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
        silhouette,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xfb101c33), Color(0xff090f25)])
              .createShader(rect));
  }

  @override
  bool shouldRepaint(PlayerDesignDemoCover oldDelegate) => false;
}

Widget _words(String str, double size,
        {Color color = Colors.white, FontWeight weight = FontWeight.w500}) =>
    Text(str,
        style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: weight,
            letterSpacing: size > 18 ? -.45 : 0,
            height: 1.13));
Widget _icon(IconData data, [double size = 20, Color color = Colors.white]) =>
    Icon(data, color: color, size: size);
Widget _line(
        {Color color = const Color(0xffbaddff),
        Color background = const Color(0xff596579)}) =>
    LinearProgressIndicator(
        value: 0,
        minHeight: 4,
        color: color,
        backgroundColor: background,
        borderRadius: BorderRadius.circular(4));

class _PlayerLook extends StatelessWidget {
  const _PlayerLook({required this.index, required this.track});
  final int index;
  final Track track;
  Widget cover(double height, {double? width, double radius = 0}) => ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
          width: width ?? double.infinity,
          height: height,
          child: SettingsPreviewCover(track: track)));
  Widget playback(
          {Color fg = Colors.white,
          Color secondary = muted,
          Color accent = ice,
          bool light = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(track.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 23,
                        height: 1.08,
                        color: fg,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: secondary))
              ])),
          _icon(CupertinoIcons.heart, 22, secondary),
          const SizedBox(width: 18),
          _icon(CupertinoIcons.ellipsis, 24, secondary)
        ]),
        const SizedBox(height: 20),
        _line(
            color: light ? accent : const Color(0xffbaddff),
            background:
                light ? const Color(0xffa7b1c0) : const Color(0xff596579)),
        const SizedBox(height: 5),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _words('0:00', 11, color: secondary),
          if (track.duration != null && track.duration! > 0)
            _words(SettingsTrackPreview.time(track.duration!), 11,
                color: secondary),
        ]),
        const SizedBox(height: 21),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _icon(CupertinoIcons.shuffle, 19, secondary),
                  _icon(CupertinoIcons.backward_fill, 29, fg),
                  GlassContainer(
                      shape: const LiquidRoundedSuperellipse(borderRadius: 35),
                      child: SizedBox.square(
                          dimension: 65,
                          child: _icon(CupertinoIcons.play_fill, 29, accent))),
                  _icon(CupertinoIcons.forward_fill, 29, fg),
                  _icon(CupertinoIcons.repeat, 19, secondary),
                ])),
        const SizedBox(height: 21),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _icon(Icons.lyrics_outlined, 20, secondary),
          const SizedBox(width: 15),
          _words('Lyrics', 12, color: secondary),
          const SizedBox(width: 39),
          _icon(Icons.queue_music, 22, secondary),
          const SizedBox(width: 13),
          _words('Queue', 12, color: secondary)
        ]),
      ]);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final reflect = index == PlayerDesign.reflect.index;
    final classic = index == PlayerDesign.classicSquare.index;
    final foreground = reflect
        ? reflectForeground(dark)
        : (dark ? Colors.white : Colors.black);
    final design = PlayerDesign.values[index];
    final focus = design == PlayerDesign.visualizer || design == PlayerDesign.lyricsFocus;
    final sleeve = design == PlayerDesign.minimal || design == PlayerDesign.cassette;
    final chrome = reflect || classic || sleeve || focus ? foreground : Colors.white;
    final base = LiquidGlassTheme.scaffoldBackground(dark);
    return ColoredBox(
        color: base,
        child: Stack(fit: StackFit.expand, children: [
          if (sleeve || focus)
            DecoratedBox(decoration: BoxDecoration(
              gradient: playerSurfaceGradient(dark, scheme.primary),
            )),
          if (sleeve)
            Positioned(
              left: 22, right: 22, top: 104, bottom: 350,
              child: PlayerSleeve(
                dark: dark, design: design, playing: false,
                artwork: SettingsPreviewCover(track: track),
              ),
            ),
          if (focus)
            Positioned(
              left: 22, right: 22, top: 104, bottom: 350,
              child: Center(child: FocusPanel(
                dark: dark, design: design, preview: true,
                artwork: SettingsPreviewCover(track: track),
              )),
            ),
          if (index == 1) ...[
            Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 530,
                child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white,
                              Colors.white,
                              Colors.transparent
                            ],
                            stops: [
                              0,
                              .77,
                              1
                            ]).createShader(bounds),
                    child: cover(530))),
            const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 105,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xB4091020), Colors.transparent])))),
          ],
          if (index == 2) ...[
            ReflectArtworkBackdrop(
                imageUrl: track.displayImage,
                dark: dark,
                cropLetterbox: identical(track, SettingsTrackPreview.example)),
            Positioned(
                top: 107,
                left: 64,
                right: 64,
                child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x8a060b19),
                                  spreadRadius: 6,
                                  blurRadius: 34,
                                  offset: Offset(0, 16))
                            ]),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: SettingsPreviewCover(track: track))))),
            Positioned(
                top: 408,
                left: 0,
                right: 0,
                child: Center(
                    child: Container(
                        width: 36,
                        height: 2,
                        decoration: BoxDecoration(
                            color: ice.withValues(alpha: .45),
                            borderRadius: BorderRadius.circular(2))))),
          ],
          if (classic) ...[
            DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(
                        center: Alignment(0, -.3),
                        radius: .95,
                        colors: [
                  Color.alphaBlend(
                      scheme.primary.withValues(alpha: dark ? .22 : .14), base),
                  base
                ]))),
            Positioned(
                top: 104,
                left: 39,
                right: 39,
                child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const [
                              BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 34,
                                  offset: Offset(0, 18))
                            ]),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SettingsPreviewCover(track: track))))),
          ],
          Positioned(
              left: 22,
              right: 21,
              top: 15,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _words('9:41', 12, color: chrome, weight: FontWeight.w800),
                    Row(children: [
                      _icon(Icons.signal_cellular_alt, 12, chrome),
                      const SizedBox(width: 3),
                      _icon(Icons.wifi, 12, chrome),
                      const SizedBox(width: 4),
                      _icon(Icons.battery_full, 14, chrome)
                    ])
                  ])),
          Positioned(
              left: 24,
              right: 24,
              top: 46,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _icon(CupertinoIcons.chevron_down, 20, chrome),
                    Container(
                        width: 34,
                        height: 4,
                        decoration: BoxDecoration(
                            color: chrome.withValues(alpha: .54),
                            borderRadius: BorderRadius.circular(10))),
                    _icon(Icons.graphic_eq_rounded, 22, chrome)
                  ])),
          Positioned(
              left: 24,
              right: 24,
              bottom: 74,
              child: reflect
                  ? ReflectControlsPanel(
                      dark: dark,
                      padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
                      child: playback(
                          fg: chrome,
                          secondary: reflectMuted(dark),
                          accent: reflectAccent(dark),
                          light: !dark))
                  : playback(
                      fg: foreground,
                      secondary: dark ? Colors.white60 : Colors.black54,
                      accent: foreground,
                      light: !dark)),
          Positioned(
              left: 129,
              right: 129,
              bottom: 9,
              child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                      color: foreground.withValues(alpha: .30),
                      borderRadius: BorderRadius.circular(10)))),
        ]));
  }
}

class PlayerDesignSettingsPage extends StatelessWidget {
  const PlayerDesignSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final style = context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    return _DesignCarousel(key: ValueKey(style), style: style);
  }
}

class _DesignCarousel extends StatefulWidget {
  const _DesignCarousel({required super.key, required this.style});

  final AppUiStyle style;

  @override
  State<_DesignCarousel> createState() => _PlayerDesignSettingsPageState();
}

class _PlayerDesignSettingsPageState extends State<_DesignCarousel> {
  late final PageController _pager;
  late int _index;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _index = context.read<SettingsService>().playerDesign.index;
    _pager = PageController(initialPage: _index, viewportFraction: .59);
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (BeatBossMotion.reduce(context)) {
      _pager.jumpToPage(index);
    } else {
      _pager.animateToPage(index,
          duration: MotionScope.resolve(context, const Duration(milliseconds: 280)),
          curve: Curves.easeOutCubic);
    }
  }

  Future<void> _save(PlayerDesign design) async {
    final settings = context.read<SettingsService>();
    if (_saving || settings.uiStyle != widget.style) return;
    setState(() => _saving = true);
    BeatBossHaptics.tap(settings);
    try {
      await settings.setPlayerDesign(design);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save the player design. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _clear() async {
    final settings = context.read<SettingsService>();
    if (_saving || settings.uiStyle != widget.style) return;
    setState(() => _saving = true);
    try {
      await settings.clearPlayerDesign();
      if (mounted && settings.uiStyle == widget.style && _pager.hasClients) {
        _goTo(settings.playerDesign.index);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final track = SettingsTrackPreview.of(context);
    final selected = context.select<SettingsService, PlayerDesign>(
        (settings) => settings.playerDesign);
    // A stored design alone is the theme's starting value, not a choice.
    final chosen = context.select<SettingsService, bool>(
        (settings) => settings.playerDesignChosen);

    final design = PlayerDesign.values[_index];
    final isSelected = (chosen || widget.style == AppUiStyle.liquid) && selected == design;
    final palette = AppTheme.previewPalette(
      widget.style,
      Theme.of(context).colorScheme,
      highContrast: MediaQuery.highContrastOf(context),
    );
    final foreground = palette.ink;
    final secondary = palette.detail;
    final highlight = palette.action;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final names = rtl
        ? const ['المربّع الكلاسيكي', 'الغلاف الممتد', 'انعكاس', 'أسطوانة', 'بسيط', 'كاسيت', 'المؤثرات', 'الكلمات']
        : playerDesignNames;
    const arabic = TextStyle(fontFamilyFallback: ['PlexArabic']);
    final reduce = BeatBossMotion.reduce(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(rtl ? 'تصميم المشغّل' : 'Player Design',
            style: arabic.copyWith(
              fontFamily: Theme.of(context).textTheme.titleLarge?.fontFamily ??
                  'Google Sans Flex',
              color: foreground,
              fontWeight: FontWeight.w800,
            )),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.56),
            radius: .98,
            colors: [palette.halo, palette.surface],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: LayoutBuilder(builder: (context, bounds) {
                final cardWidth = math.min(210.0, bounds.maxWidth * 210 / 390);
                final cardHeight = cardWidth * 424 / 210;
                final scale = cardWidth / 210;
                return ListView(
                  padding: const EdgeInsets.only(top: 16, bottom: 24),
                  children: [
                    Center(
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                                rtl ? 'معاينة · ${track.title}' :
                                identical(track, SettingsTrackPreview.example)
                                    ? 'Example: ${track.title}'
                                    : 'Previewing ${track.title}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: arabic.copyWith(
                                    color: secondary, fontSize: 14)))),
                    const SizedBox(height: 16),
                    // Clip to screen width, but leave room for the cards to drop.
                    ClipRect(
                      child: SizedBox(
                        height: cardHeight + 24 * scale,
                        child: PageView.builder(
                          key: const ValueKey('player-design-carousel'),
                          clipBehavior: Clip.none,
                          controller: _pager,
                          allowImplicitScrolling: true,
                          itemCount: PlayerDesign.values.length,
                          onPageChanged: (index) =>
                              setState(() => _index = index),
                          itemBuilder: (context, index) => Align(
                            alignment: const Alignment(0, -.75),
                            child: AnimatedBuilder(
                              animation: _pager,
                              child: ExcludeSemantics(
                                  child: FittedBox(
                                fit: BoxFit.contain,
                                child: SizedBox(
                                    width: 390,
                                    height: 844,
                                    child: RepaintBoundary(
                                        child: widget.style != AppUiStyle.liquid
                                            ? ExcludeFocus(child: IgnorePointer(
                                                child: MediaQuery(
                                                  data: MediaQuery.of(context).copyWith(
                                                    size: const Size(390, 844),
                                                    padding: EdgeInsets.zero,
                                                    viewPadding: EdgeInsets.zero,
                                                    viewInsets: EdgeInsets.zero,
                                                  ),
                                                  child: DesignNowPlaying(
                                                    topInset: 28, bottomInset: 16,
                                                    previewTrack: track,
                                                    previewDesign: PlayerDesign.values[index],
                                                  ),
                                                ),
                                              ))
                                            : index == PlayerDesign.vinyl.index
                                            ? VinylDesignPreview(track: track)
                                            : _PlayerLook(
                                                index: index, track: track))),
                              )),
                              builder: (context, child) {
                                final position = _pager.hasClients
                                    ? _pager.page ?? _index.toDouble()
                                    : _index.toDouble();
                                final distance =
                                    (position - index).clamp(-1.0, 1.0);
                                final away = distance.abs();
                                final matrix = Matrix4.identity();
                                if (!reduce) {
                                  matrix.setEntry(3, 2, .0012);
                                  matrix.rotateY(-distance * .24);
                                  matrix.rotateZ(-distance * .095);
                                }
                                // Only move the card down; keep the approved tilt and perspective.
                                final drop =
                                    reduce ? 0.0 : 16 * scale * away * away;
                                return Transform.translate(
                                  key: ValueKey(
                                      'player-design-card-${PlayerDesign.values[index].id}'),
                                  offset: Offset(0, drop),
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: matrix,
                                    child: Transform.scale(
                                      scale: reduce ? .96 : 1 - .09 * away,
                                      child: SizedBox(
                                          width: cardWidth,
                                          height: cardHeight,
                                          child: SettingsPreviewIphone(
                                            highlight: Color.lerp(
                                                highlight,
                                                const Color(0xff717b8b),
                                                away * .80),
                                            child: child!,
                                          )),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(child: SizedBox(
                      width: bounds.maxWidth < 352 ? 176 : 352,
                      child: Wrap(alignment: WrapAlignment.center, children: [
                      for (var i = 0; i < PlayerDesign.values.length; i++)
                        Semantics(
                          button: true,
                          selected: i == _index,
                          label: rtl ? 'معاينة ${names[i]}' : 'Preview ${names[i]}',
                          child: InkWell(
                            onTap: () => _goTo(i),
                            borderRadius: BorderRadius.circular(18),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                  child: Container(
                                width: i == _index ? 18 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _index
                                      ? highlight
                                      : secondary.withValues(alpha: .50),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              )),
                            ),
                          ),
                        ),
                    ]))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(children: [
                        Semantics(
                          liveRegion: true,
                          header: true,
                          child: Text(names[_index],
                            textAlign: TextAlign.center,
                            style: arabic.copyWith(
                              color: foreground,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(widget.style != AppUiStyle.liquid && _index >= 1 && _index <= 3
                          ? (rtl ? const ['غلاف بحواف مستقيمة', 'انعكاس الغلاف', 'غلاف أسطواني بملصق مركزي'][_index - 1]
                              : const ['Square artwork with straight edges.', 'Artwork with a reflected edge.', 'A record with a centre label.'][_index - 1])
                          : rtl ? const [
                          'غلاف مربع وخلفية بسيطة.',
                          'غلاف ممتد يتلاشى عند الحواف.',
                          'ألوان الغلاف خلف عناصر التحكم.',
                          'أسطوانة دوّارة بذراع متحرّك وصورة الألبوم.',
                          'غلاف صغير بإطار بسيط.',
                          'شريط بغلاف الأغنية وبكرتين تدوران أثناء التشغيل.',
                          'مؤثرات تتفاعل مع الموسيقى أثناء التشغيل.',
                          'اضغط على سطر متزامن للانتقال إليه.',
                        ][_index] : _descriptions[_index],
                            textAlign: TextAlign.center,
                            style: arabic.copyWith(color: secondary, fontSize: 14)),
                        const SizedBox(height: 17),
                        FilledButton.icon(
                          onPressed: isSelected || _saving
                              ? null
                              : () => _save(design),
                          icon: Icon(
                              isSelected
                                  ? Icons.check
                                  : Icons.check_circle_outline,
                              size: 18),
                          label: Text(isSelected
                              ? (rtl ? 'محدّد' : 'Selected')
                              : (rtl ? 'استخدم هذا التصميم' : 'Use this design'),
                              style: arabic),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(128, 48),
                              backgroundColor: palette.action,
                              foregroundColor: palette.onAction,
                              disabledBackgroundColor: Color.alphaBlend(
                                  highlight.withValues(alpha: .10), palette.surface),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(widget.style.defaultCoverRadius),
                              ),
                              disabledForegroundColor: secondary),
                        ),
                        if (chosen)
                          TextButton(
                            onPressed: _saving ? null : _clear,
                            style: TextButton.styleFrom(
                                foregroundColor: secondary),
                            child: Text(
                                rtl
                                    ? 'استخدم مشغّل الثيم'
                                    : 'Use this theme\'s player',
                                style: arabic),
                          ),
                        const SizedBox(height: 13),
                        Text(rtl ? 'اسحب لمقارنة التصاميم' : 'Swipe to compare looks',
                            style: arabic.copyWith(color: secondary, fontSize: 12)),
                      ]),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
