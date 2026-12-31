import '../../core/models/models.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/liquid_theme.dart';
import 'settings_track_preview.dart';

const _descriptions = [
  'A fresh green accent.',
  'A crisp blue glow.',
  'Soft purple with a midnight edge.',
  'A vivid rose for playback controls.',
  'Warm gold, like a late-night glow.',
  'A cool, sea-green accent.',
  'Bright orange with a warm edge.',
  'A quiet blue-purple accent.',
  'A bright pop of pink.',
  'Clear, bright blue-green.',
  'Sharp, yellow-green highlights.',
  'Neutral, near-white highlights.',
  'A strong, warm red.',
];

const _marks = [
  Icons.graphic_eq_rounded,
  Icons.bolt_rounded,
  Icons.nightlight_round,
  Icons.favorite_border_rounded,
  Icons.sunny,
  Icons.water_rounded,
  Icons.wb_twilight,
  Icons.blur_on_rounded,
  Icons.star_border_rounded,
  Icons.water_drop_outlined,
  Icons.eco_outlined,
  Icons.diamond_outlined,
  Icons.local_fire_department_outlined,
];

Color _pale(Color color) => Color.lerp(color, Colors.white, .4)!;
Color _tone(Color color, Color base, double level) =>
    Color.alphaBlend(color.withValues(alpha: level), base);

class AccentThemePicker extends StatefulWidget {
  const AccentThemePicker({
    super.key,
    required this.current,
    required this.onPreview,
    required this.onCustom,
    required this.onFont,
    required this.fontLabel,
    required this.fontValue,
  });
  final Color current;
  final ValueChanged<int> onPreview;
  final VoidCallback onCustom;
  final VoidCallback onFont;
  final String fontLabel;
  final String fontValue;

  @override
  State<AccentThemePicker> createState() => _AccentThemePickerState();
}

class _AccentThemePickerState extends State<AccentThemePicker> {
  static const presets = AppTheme.accentPresets;
  static const visibleCount = 5;
  bool _expanded = false;

  Widget _featured(int i, Track track) {
    final accent = presets[i].color;
    final title = presets[i].name;
    final selected = widget.current == accent;
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return _AccentSurface(
        accent: accent,
        selected: selected,
        radius: 24,
        featured: true,
        onTap: () => widget.onPreview(i),
        child: Padding(
            padding: const EdgeInsets.all(9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(children: [
                  _MiniPlayerPreview(accent: accent, track: track),
                  if (selected)
                    PositionedDirectional(
                        top: 0, end: 0, child: _SelectedBadge(accent)),
                ]),
                const SizedBox(height: 7),
                DecoratedBox(
                    decoration: BoxDecoration(
                      color: _tone(accent,
                          dark ? const Color(0xff1c2330) : Colors.white, .10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withValues(alpha: .19)),
                    ),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 9),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onSurface)),
                              const SizedBox(height: 3),
                              Text(_descriptions[i],
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant)),
                            ]))),
              ],
            )));
  }

  Widget _row(int i) {
    final accent = presets[i].color;
    final selected = widget.current == accent;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: _AccentSurface(
          accent: accent,
          selected: selected,
          onTap: () => widget.onPreview(i),
          child: ListTile(
            leading: _Swatches(accent, _marks[i]),
            title: Text(presets[i].name,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(_descriptions[i],
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            trailing: selected
                ? _SelectedBadge(accent)
                : const Icon(Icons.chevron_right_rounded, size: 19),
          ),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final track = SettingsTrackPreview.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selectedIndex = presets.indexWhere((p) => p.color == widget.current);
    // Keep a selected color visible even if it normally lives in the expanded group.
    final rows = [
      2,
      3,
      4,
      if (!_expanded && selectedIndex >= visibleCount) selectedIndex
    ];
    final remaining = [for (var i = visibleCount; i < presets.length; i++) i];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Accent themes',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(
          'Accent colors apply across BeatBoss. Album art can still tint Now Playing.',
          style: TextStyle(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        return box.maxWidth < 290 || textScale > 1.35
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _featured(0, track),
                const SizedBox(height: 9),
                _featured(1, track)
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _featured(0, track)),
                const SizedBox(width: 9),
                Expanded(child: _featured(1, track))
              ]);
      }),
      const SizedBox(height: 13),
      for (final i in rows) _row(i),
      _UtilityTile(
        icon: Icons.palette_outlined,
        title: 'All ${presets.length} accent colors',
        label: _expanded ? 'Show less' : 'See all',
        onTap: () => setState(() => _expanded = !_expanded),
        trailing: Icon(
            _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            size: 20),
      ),
      if (_expanded) ...[
        const SizedBox(height: 7),
        for (final i in remaining) _row(i)
      ],
      const SizedBox(height: 7),
      _UtilityTile(
          icon: Icons.colorize_rounded,
          title: 'Custom color',
          label: selectedIndex < 0 ? 'Selected' : 'Choose',
          onTap: widget.onCustom,
          trailing: selectedIndex < 0 ? _SelectedBadge(widget.current) : null),
      const SizedBox(height: 7),
      _UtilityTile(
          icon: Icons.text_fields_rounded,
          title: widget.fontLabel,
          label: widget.fontValue,
          onTap: widget.onFont),
    ]);
  }
}

class _AccentSurface extends StatelessWidget {
  const _AccentSurface(
      {required this.accent,
      required this.selected,
      required this.onTap,
      required this.child,
      this.radius = 19,
      this.featured = false});
  final Color accent;
  final bool selected, featured;
  final double radius;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final base = dark ? const Color(0xff101522) : scheme.surface;
    final border = BorderRadius.circular(radius);
    final outline = selected
        ? (dark ? _pale(accent) : _tone(Colors.black, accent, .29))
        : _tone(accent, scheme.onSurface, .58)
            .withValues(alpha: dark ? .33 : .27);
    return Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _tone(accent, base, featured ? .29 : .20),
                      _tone(accent, base, .05)
                    ]),
                borderRadius: border,
                border: Border.all(color: outline, width: selected ? 1.6 : 1),
              ),
              child: InkWell(borderRadius: border, onTap: onTap, child: child)),
        ));
  }
}

class _SelectedBadge extends StatelessWidget {
  const _SelectedBadge(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: _pale(color))),
      child: Icon(Icons.check_rounded,
          size: 17,
          color:
              color.computeLuminance() > .179 ? Colors.black : Colors.white));
}

class _Swatches extends StatelessWidget {
  const _Swatches(this.color, this.icon);
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 61,
      height: 36,
      child: Stack(children: [
        for (var i = 0; i < 3; i++)
          PositionedDirectional(
              start: i * 13,
              top: 2,
              child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: [
                        _tone(Colors.black, color, .36),
                        color,
                        _pale(color)
                      ][i],
                      border: Border.all(
                          color: _pale(color).withValues(alpha: .69))),
                  child: i == 2
                      ? Icon(icon, size: 16, color: const Color(0xff111928))
                      : null)),
      ]));
}

class _UtilityTile extends StatelessWidget {
  const _UtilityTile(
      {required this.icon,
      required this.title,
      required this.label,
      required this.onTap,
      this.trailing});
  final IconData icon;
  final String title, label;
  final VoidCallback onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(17);
    return Material(
        color: _tone(scheme.onSurface, scheme.surface, .045),
        borderRadius: radius,
        child: ListTile(
          shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: scheme.onSurface.withValues(alpha: .17))),
          onTap: onTap,
          leading: Icon(icon, size: 19),
          minTileHeight: 48,
          title: Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .33),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                    child: Text(label,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant))),
                const SizedBox(width: 4),
                trailing ?? const Icon(Icons.chevron_right_rounded, size: 18)
              ])),
        ));
  }
}

class _MiniPlayerPreview extends StatelessWidget {
  const _MiniPlayerPreview({required this.accent, required this.track});
  final Color accent;
  final Track track;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Center(
            child: SizedBox(
          width: 96,
          height: 170,
          child: SettingsPreviewIphone(
            highlight: accent.withValues(alpha: .7),
            compact: true,
            child: ColoredBox(
              color: const Color(0xff0c1119),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 15, 7, 7),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Now Playing',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      SizedBox(
                          height: 60,
                          child: ClipRRect(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(6)),
                              child: SettingsPreviewCover(track: track))),
                      const SizedBox(height: 5),
                      Text(track.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.w800,
                              height: 1.12)),
                      const SizedBox(height: 5),
                      LinearProgressIndicator(
                          value: 0,
                          minHeight: 2,
                          color: accent,
                          backgroundColor: Colors.white24,
                          borderRadius: BorderRadius.circular(3)),
                      const SizedBox(height: 4),
                      Center(
                          child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                  color: accent, shape: BoxShape.circle),
                              child: const Icon(Icons.play_arrow_rounded,
                                  color: Color(0xff0b1420), size: 13))),
                      const Spacer(),
                      Center(
                          child: Container(
                              width: 26,
                              height: 2,
                              decoration: BoxDecoration(
                                  color: Colors.white38,
                                  borderRadius: BorderRadius.circular(4)))),
                    ]),
              ),
            ),
          ),
        )),
      );
}

class AccentThemeDetail extends StatelessWidget {
  const AccentThemeDetail(
      {super.key,
      required this.index,
      required this.current,
      required this.onApply,
      required this.tint,
      required this.savedTint,
      required this.onTintChanged});
  final int index;
  final Color current;
  final VoidCallback? onApply;
  final double tint, savedTint;
  final ValueChanged<double>? onTintChanged;

  @override
  Widget build(BuildContext context) {
    final track = SettingsTrackPreview.of(context);
    final preset = AppTheme.accentPresets[index];
    final accent = preset.color, displayAccent = _pale(accent);
    final selected = accent == current;
    final changed = tint != savedTint;
    final tintMaterial = LiquidGlassTheme.dockTintSettings(context,
        accent: accent, amount: tint);
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final previewForeground = dark ? Colors.white : const Color(0xff172032);
    final previewAccent =
        LiquidGlassTheme.dockAccentForeground(context, accent);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      Center(
          child: SizedBox(
              width: 188,
              height: 373,
              child: SettingsPreviewIphone(
                  child: Stack(fit: StackFit.expand, children: [
                const ColoredBox(color: Color(0xff0a101a)),
                Positioned(
                    top: 54,
                    left: 0,
                    right: 0,
                    height: 178,
                    child: SettingsPreviewCover(track: track)),
                const Positioned(
                    top: 10,
                    left: 14,
                    right: 14,
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('9:41',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 8)),
                          Icon(CupertinoIcons.battery_full,
                              color: Colors.white, size: 12)
                        ])),
                Positioned(
                    bottom: 7,
                    left: 63,
                    right: 63,
                    child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(99)))),
                const PositionedDirectional(
                    top: 36,
                    start: 15,
                    end: 15,
                    child: Text('LIQUID GLASS PREVIEW',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                            color: Colors.white))),
                PositionedDirectional(
                    bottom: 72,
                    start: 14,
                    end: 14,
                    child: GlassContainer(
                        shape:
                            const LiquidRoundedSuperellipse(borderRadius: 19),
                        child: Padding(
                            padding: const EdgeInsets.all(9),
                            child: Row(children: [
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(track.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 10,
                                            height: 1.1,
                                            fontWeight: FontWeight.w800,
                                            color: previewForeground)),
                                    Text(track.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 8,
                                            color: previewForeground.withValues(
                                                alpha: .81))),
                                  ])),
                              Icon(CupertinoIcons.play_fill,
                                  color: previewAccent, size: 17),
                            ])))),
                PositionedDirectional(
                  bottom: 17,
                  start: 9,
                  end: 9,
                  child: ExcludeSemantics(
                      child: IgnorePointer(
                          child: GlassTabBar.bottom(
                    verticalPadding: 0,
                    horizontalPadding: 0,
                    barHeight: 48,
                    barBorderRadius: 25,
                    iconSize: 16,
                    selectedIndex: 0,
                    selectedIconColor: previewAccent,
                    onTabSelected: (_) {},
                    settings: tintMaterial,
                    tabs: const [
                      GlassTab(icon: Icon(CupertinoIcons.house_fill)),
                      GlassTab(icon: Icon(CupertinoIcons.music_albums_fill)),
                      GlassTab(icon: Icon(CupertinoIcons.search)),
                      GlassTab(icon: Icon(CupertinoIcons.gear_alt_fill)),
                    ],
                  ))),
                ),
              ])))),
      const SizedBox(height: 15),
      Text(_descriptions[index],
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('Previewed in Liquid Glass. Your app style stays the same.',
          style: TextStyle(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 17),
      LiquidGlassTheme.glassSurface(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text('Glass tint',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800))),
            Text('${(tint * 100).round()}%',
                style: TextStyle(color: scheme.onSurfaceVariant)),
          ]),
          Semantics(
              label: 'Glass tint',
              child: Slider(
                value: tint,
                divisions: 20,
                activeColor: _tone(accent, scheme.onSurface, .68),
                semanticFormatterCallback: (value) =>
                    '${(value * 100).round()} percent tinted',
                onChanged: onTintChanged,
              )),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Clear', style: TextStyle(color: scheme.onSurfaceVariant)),
            Text('Tinted', style: TextStyle(color: scheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 8),
          Text(
              'Applies to the Liquid Glass bottom dock. Save to keep your change.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 20),
      FilledButton.icon(
          onPressed: selected && !changed ? null : onApply,
          style: FilledButton.styleFrom(
              backgroundColor: displayAccent,
              foregroundColor: const Color(0xff08121d),
              minimumSize: const Size.fromHeight(46)),
          icon: Icon(selected ? Icons.check_rounded : Icons.palette_outlined,
              size: 18),
          label: Text(
              selected
                  ? (changed ? 'Save glass tint' : 'Selected')
                  : 'Use ${preset.name}',
              textAlign: TextAlign.center)),
    ]);
  }
}
