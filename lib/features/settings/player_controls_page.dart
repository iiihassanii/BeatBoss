import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/player_controls.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../player/widgets/artwork_swipe_deck.dart';
import '../player/widgets/player_shortcuts.dart';

class PlayerControlsPage extends StatelessWidget {
  const PlayerControlsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return _Editor(key: ValueKey(settings.uiStyle), style: settings.uiStyle,
        original: settings.extraControls, swipe: settings.trackSwipe);
  }
}

class _Editor extends StatefulWidget {
  const _Editor({super.key, required this.style, required this.original, required this.swipe});

  final AppUiStyle style;
  final List<ExtraControl> original;
  final TrackSwipe swipe;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late List<ExtraControl> items = [...widget.original];
  late TrackSwipe swipe = widget.swipe;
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
      await settings.setPlayerControls(items, swipe);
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
    void showHint(String label) => setState(() => feedback = label);
    final colors = Theme.of(context).colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final changed = !listEquals(items, widget.original) || swipe != widget.swipe;
    final hint = switch (swipe) {
      TrackSwipe.standard => 'Left skips forward · Right goes back',
      TrackSwipe.reverse => 'Left goes back · Right skips forward',
      TrackSwipe.off => 'Track swipes disabled',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Player controls')),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Material(
            color: Color.alphaBlend(accent.withValues(alpha: .09), colors.surface),
            borderRadius: BorderRadius.circular(22),
            child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
              if (!canSwipe && feedback != null)
                Semantics(liveRegion: true, child: Text(feedback!)),
              if (canSwipe) ArtworkSwipeDeck(
                key: ValueKey(swipe), swipe: swipe, trackKey: 'preview',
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
              PlayerShortcuts(items: items, color: colors.onSurface, style: widget.style,
                    onFavourite: favourite ? () => showHint('Favourite') : null,
                    onAdd: mornye ? () => showHint('Add to library') : null,
                    onOutput: mornye ? () => showHint('Audio output') : null,
                    onAction: (action) => setState(() => feedback = action.label)),
            ])),
          ),
          const SizedBox(height: 12),
          const Text('Try the controls above. Your music keeps playing.'),
          const SizedBox(height: 20),
          if (canSwipe) ...[
          Text('Track swipes', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(covers ? 'On swipeable covers and custom Mini Players.'
              : 'On custom Mini Players. The original theme bar keeps its own gestures.'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final mode in TrackSwipe.values)
              ChoiceChip(label: Text(mode.label), selected: swipe == mode,
                  onSelected: (_) => setState(() {
                    swipe = mode;
                    feedback = null;
                  })),
          ]),
          ],
          ...[
            const SizedBox(height: 20),
            Text('Now Playing shortcuts', style: Theme.of(context).textTheme.titleMedium),
            const Text('Choose and order the buttons below the portrait playback controls.'),
            const SizedBox(height: 8),
            for (final action in [...items, ...ExtraControl.values.where((a) => !items.contains(a))])
              Row(key: ValueKey('edit-${action.id}'), children: [
                Expanded(child: Row(children: [
                  Checkbox(
                    value: items.contains(action),
                    semanticLabel: action.label,
                    onChanged: (enabled) => setState(() {
                      if (enabled == true) {
                        items.add(action);
                      } else {
                        items.remove(action);
                      }
                      feedback = null;
                    }),
                  ),
                  Expanded(child: Text(action.label)),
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
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: accent),
              onPressed: saving ? null : () => setState(() {
                items = [...ExtraControl.defaults];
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
