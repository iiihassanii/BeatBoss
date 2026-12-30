import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/mini_player_design.dart';
import '../../core/models/models.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../player/widgets/mini_strip.dart';
import 'settings_track_preview.dart';

class MiniPlayerPicker extends StatelessWidget {
  const MiniPlayerPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final sample = SettingsTrackPreview.of(context);
    final track = identical(sample, SettingsTrackPreview.example)
        ? Track(id: 'mini-preview', title: 'Night Signals', artist: 'Studio Demo')
        : sample;
    return _MiniChoices(key: ValueKey(settings.uiStyle),
        style: settings.uiStyle, initial: settings.miniDesign, track: track,
        vinyl: settings.uiStyle == AppUiStyle.liquid && settings.miniPlayerVinyl);
  }
}

class _MiniChoices extends StatefulWidget {
  const _MiniChoices({super.key, required this.style, required this.initial,
      required this.track, required this.vinyl});
  final AppUiStyle style;
  final MiniPlayerDesign? initial;
  final Track track;
  final bool vinyl;

  @override
  State<_MiniChoices> createState() => _MiniChoicesState();
}

class _MiniChoicesState extends State<_MiniChoices> {
  late MiniPlayerDesign? draft = widget.initial;
  bool saving = false;

  Future<void> save() async {
    final settings = context.read<SettingsService>();
    if (saving || settings.uiStyle != widget.style) return;
    setState(() => saving = true);
    try {
      await settings.setMiniDesign(draft);
      if (mounted && settings.uiStyle == widget.style) Navigator.maybePop(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    return Scaffold(
      appBar: AppBar(title: const Text('Mini Player')),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          children: [
            const Text('Choose a layout for this theme. Preview controls won’t affect playback.'),
            const SizedBox(height: 10),
            for (final design in MiniPlayerDesign.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  selected: draft == design, button: true, label: design.label,
                  child: InkWell(
                    key: ValueKey('mini-choice-${design.id}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: saving ? null : () => setState(() => draft = design),
                    child: ExcludeSemantics(child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(children: [
                        Row(children: [
                          Icon(draft == design ? Icons.check_circle : Icons.radio_button_unchecked,
                              size: 20, color: draft == design ? accent : colors.onSurfaceVariant),
                          const SizedBox(width: 8),
                          Expanded(child: Text(design.label,
                              style: const TextStyle(fontWeight: FontWeight.w600))),
                        ]),
                        const SizedBox(height: 7),
                        IgnorePointer(child: MiniStrip(design: design, track: widget.track,
                            vinyl: widget.vinyl)),
                      ]),
                    )),
                  ),
                ),
              ),
          ],
        )),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            TextButton(
              onPressed: saving || draft == null ? null : () => setState(() => draft = null),
              style: TextButton.styleFrom(foregroundColor: accent),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (draft == null) const Icon(Icons.check, size: 16),
                const Text('Theme default'),
              ]),
            ),
            FilledButton(
              onPressed: saving || draft == widget.initial ? null : save,
              style: FilledButton.styleFrom(backgroundColor: accent,
                  foregroundColor: AppTheme.labelAccent(colors.surface, accent),
                  minimumSize: const Size(94, 48)),
              child: const Text('Apply'),
            ),
          ]),
        ),
      ])),
    );
  }
}
