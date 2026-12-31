import '../player/widgets/cover_lyrics.dart';
import '../player/widgets/transport_row.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/player_controls.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/settings_kit.dart';
import '../player/widgets/artwork_swipe_deck.dart';
import '../player/widgets/player_shortcuts.dart';

class PlayerControlsPage extends StatelessWidget {
  const PlayerControlsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return _Editor(key: ValueKey(settings.uiStyle), style: settings.uiStyle,
        lyrics: settings.coverLyrics, order: settings.transportOrder, hold: settings.coverHold, doubleTap: settings.doubleTapCover, original: settings.extraControls, swipe: settings.trackSwipe);
  }
}

class _Editor extends StatefulWidget {
  const _Editor({super.key, required this.style, required this.lyrics, required this.order, required this.hold, required this.doubleTap, required this.original, required this.swipe});

  final AppUiStyle style;
  final List<ExtraControl> original;
  final TrackSwipe swipe;
  final CoverLyrics lyrics;
  final TransportOrder order;
  final ExtraControl? hold;
  final bool doubleTap;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late List<ExtraControl> items = [...widget.original];
  late TrackSwipe swipe = widget.swipe;
  late bool doubleTap = widget.doubleTap;
  late ExtraControl? hold = widget.hold;
  late TransportOrder order = widget.order;
  late CoverLyrics lyrics = widget.lyrics;
  bool saving = false;
  String? feedback;

  void move(int from, int to) {
    setState(() {
      final item = items.removeAt(from);
      items.insert(to, item);
      feedback = null;
    });
  }

  Future<void> apply() async {
    final settings = context.read<SettingsService>();
    if (saving || settings.uiStyle != widget.style) return;
    setState(() => saving = true);
    try {
      await settings.setPlayerControls(items, swipe, doubleTap: doubleTap, lyrics: lyrics, order: order, holdId: hold?.id ?? 'off');
      if (mounted && settings.uiStyle == widget.style) Navigator.maybePop(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mornye = widget.style == AppUiStyle.mornye;
    final covers = !mornye && widget.style != AppUiStyle.aurora;
    final favourite = covers && widget.style != AppUiStyle.monolith &&
        widget.style != AppUiStyle.liquid;
    final mini = context.watch<SettingsService>().miniDesign != null;
    final canSwipe = covers || mini;
    void toggle(ExtraControl action) => setState(() {
      if (!items.remove(action)) items.add(action);
      feedback = null;
    });
    void showHint(String label) => setState(() => feedback = label);
    final colors = Theme.of(context).colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final changed = lyrics != widget.lyrics || order != widget.order || hold != widget.hold || doubleTap != widget.doubleTap || !listEquals(items, widget.original) || swipe != widget.swipe;
    final hint = switch (swipe) {
      TrackSwipe.standard => 'Left skips forward · Right goes back',
      TrackSwipe.reverse => 'Left goes back · Right skips forward',
      TrackSwipe.off => 'Track swipes disabled',
    };

    final preview = Material(
            color: Color.alphaBlend(accent.withValues(alpha: .09), colors.surface),
            borderRadius: BorderRadius.circular(22),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
              if (!canSwipe && feedback != null)
                Semantics(liveRegion: true, child: Text(feedback!)),
              if (canSwipe) ArtworkSwipeDeck(
                key: ValueKey(swipe), swipe: swipe, trackKey: 'preview',
                onLongPress: covers && hold != null
                    ? () => showHint('${hold!.label} · Preview only') : null,
                onDoubleTap: covers && doubleTap
                    ? () => showHint('Favourite toggled · Preview only') : null,
                onNext: () => setState(() => feedback = 'Next track'),
                onPrevious: () => setState(() => feedback = 'Previous track'),
                child: SizedBox(width: double.infinity, child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(children: [
                    Icon(Icons.swipe_rounded, color: accent, size: 32),
                    const SizedBox(height: 8),
                    Semantics(liveRegion: true, child: Text(feedback ?? hint,
                        textAlign: TextAlign.center)),
                  ]),
                )),
              ),
              if (items.isEmpty && !favourite && !mornye)
                const Padding(padding: EdgeInsets.all(8),
                  child: Text('No shortcuts shown')),
              PlayerShortcuts(items: items, color: colors.onSurface, style: widget.style,
                    onFavourite: favourite ? () => showHint('Favourite') : null,
                    onAdd: mornye ? () => showHint('Add to library') : null,
                    onOutput: mornye ? () => showHint('Audio output') : null,
                    onAction: (action) => setState(() => feedback = action.label)),
            ])),
          );
    // Leave space for controls on short screens and at large text scales.
    final size = MediaQuery.sizeOf(context);
    final pinPreview = size.height >= 680 && size.width >= 340 &&
        MediaQuery.textScalerOf(context).scale(16) <= 21;
    return Scaffold(
      appBar: AppBar(title: const Text('Player controls')),
      body: SafeArea(child: Column(children: [
        if (pinPreview) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: preview),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          if (!pinPreview) preview,
          const SizedBox(height: 12),
          const Text('Try the controls above. Your music keeps playing.'),
          const SizedBox(height: 20),
          if (canSwipe) ...[
          SettingsSectionHeader('Track swipes'),
          const SizedBox(height: 6),
          Text(covers ? 'On swipeable covers and custom Mini Players.'
              : 'On custom Mini Players. The original theme bar keeps its own gestures.'),
          const SizedBox(height: 8),
          SettingsGroupCard(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final mode in TrackSwipe.values)
                  ChoiceChip(label: Text(mode.label), selected: swipe == mode,
                      onSelected: (_) => setState(() {
                        swipe = mode;
                        feedback = null;
                      })),
              ]),
            ),
          ]),
          ],
          ...[
            const SizedBox(height: 20),
            SettingsSectionHeader('Now Playing shortcuts'),
            const Text('Choose and order the buttons below the portrait playback controls.'),
            const SizedBox(height: 8),
            for (final action in [...items, ...ExtraControl.values.where((a) => !items.contains(a))])
              Row(key: ValueKey('edit-${action.id}'), children: [
                Expanded(child: Row(children: [
                  Checkbox(
                    value: items.contains(action),
                    semanticLabel: action.label,
                    onChanged: (_) => toggle(action),
                  ),
                  Expanded(child: InkWell(
                    excludeFromSemantics: true,
                    onTap: () => toggle(action),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(alignment: AlignmentDirectional.centerStart,
                        child: Text(action.label)),
                    ),
                  )),
                ])),
                if (items.contains(action)) ...[
                  IconButton(tooltip: 'Move ${action.label} up',
                    onPressed: items.first == action ? null :
                        () => move(items.indexOf(action), items.indexOf(action) - 1),
                    icon: const Icon(Icons.arrow_upward_rounded)),
                  IconButton(tooltip: 'Move ${action.label} down',
                    onPressed: items.last == action ? null :
                        () => move(items.indexOf(action), items.indexOf(action) + 1),
                    icon: const Icon(Icons.arrow_downward_rounded)),
                ],
              ]),
          ],
          if (covers) SettingsGroupCard(children: [
            SettingsSwitchRow(
              label: 'Double-tap cover to favourite',
              subtitle: 'Try it above. Applies to swipeable artwork only.',
              icon: Icons.favorite_border_rounded,
              value: doubleTap,
              onChanged: saving ? null : (value) => setState(() {
                doubleTap = value;
                feedback = value ? 'Double-tap here to try' : null;
              }),
            ),
          ]),
          if (covers) ...[
            const SizedBox(height: 12),
            SettingsSectionHeader('Hold artwork'),
            const Text('Press and hold the preview to try your shortcut.'),
            SettingsGroupCard(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final option in <ExtraControl?>[null, ...ExtraControl.values])
                    ChoiceChip(
                      key: ValueKey('hold-${option?.id ?? 'off'}'),
                      label: Text(option?.label ?? 'Off'),
                      selected: hold == option,
                      onSelected: saving ? null : (_) => setState(() {
                        hold = option;
                        feedback = option == null ? null : 'Press and hold here';
                      }),
                    ),
                ]),
              ),
            ]),
          ],
          const SizedBox(height: 20),
          SettingsSectionHeader(ar ? 'أزرار التشغيل' : 'Playback buttons'),
          const SizedBox(height: 8),
          Material(
            color: Color.alphaBlend(accent.withValues(alpha: .09), colors.surface),
            borderRadius: BorderRadius.circular(18),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 10),
              child: TransportRow(order: order, children: [
                for (final pair in [
                  (Icons.shuffle, 'Shuffle'), (Icons.skip_previous, 'Previous'),
                  (Icons.play_circle_fill, 'Play'), (Icons.skip_next, 'Next'),
                  (Icons.repeat, 'Repeat'),
                ])
                  IconButton(
                    tooltip: pair.$2,
                    icon: Icon(pair.$1, size: pair.$2 == 'Play' ? 32 : 22),
                    onPressed: () => showHint('${pair.$2} · Preview only'),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          SettingsGroupCard(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final item in TransportOrder.values)
                  ChoiceChip(
                    key: ValueKey('transport-${item.id}'),
                    label: Text(ar ? item.arabic : item.label),
                    selected: order == item,
                    onSelected:
                        saving ? null : (_) => setState(() => order = item),
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          SettingsSectionHeader(ar ? 'الكلمات على الغلاف' : 'Lyrics on artwork'),
          const SizedBox(height: 10),
          SizedBox(height: 214, child: CoverWithLyrics(
            preview: lyrics,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [accent, const Color(0xFF18142D)])),
              child: const Icon(Icons.album, color: Colors.white38, size: 110),
            ),
          )),
          const SizedBox(height: 8),
          SettingsGroupCard(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final mode in CoverLyrics.values)
                  ChoiceChip(
                      label: Text(ar ? mode.arabic : mode.label),
                      selected: lyrics == mode,
                      onSelected: saving
                          ? null
                          : (_) => setState(() => lyrics = mode)),
              ]),
            ),
          ]),
          Text(ar ? 'عرض السطر الحالي أو ثلاثة أسطر يحتاج كلمات متزامنة.'
              : 'Current and three-line modes need synced lyrics. Focus layouts keep their own content.'),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: accent),
              onPressed: saving ? null : () => setState(() {
                lyrics = CoverLyrics.hidden;
                order = TransportOrder.standard;
                items = [...ExtraControl.defaults];
                if (covers) {
                  doubleTap = false;
                  hold = null;
                }
                if (canSwipe) swipe = TrackSwipe.standard;
                feedback = null;
              }),
              child: const Text('Reset'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: accent,
                foregroundColor: AppTheme.labelAccent(colors.surface, accent),
                minimumSize: const Size(100, 48)),
              onPressed: changed && !saving ? apply : null,
              child: const Text('Apply'),
            ),
          ])),
      ])),
    );
  }
}
