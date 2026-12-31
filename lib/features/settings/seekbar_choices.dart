import 'package:flutter/material.dart';
import '../player/player_seekbar.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/settings_kit.dart';

/// The preview owns its scrub position and never receives an audio service.
class SeekbarChoices extends StatefulWidget {
  const SeekbarChoices({
    super.key,
    required this.current,
    required this.thickness,
    required this.amplitude,
    required this.onApply,
  });

  final String current;
  final double thickness, amplitude;
  final ValueChanged<String> onApply;

  @override
  State<SeekbarChoices> createState() => _SeekbarChoicesState();
}

class _SeekbarChoicesState extends State<SeekbarChoices> {
  late String draft = widget.current;
  int position = 420;

  @override
  void didUpdateWidget(SeekbarChoices oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current) draft = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final colors = theme.colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final changed = draft != widget.current;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: colors.onSurface.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: PlayerSeekBar(
            style: draft,
            accentColor: colors.primary,
            value: position,
            bufferedValue: 740,
            seed: 'settings_preview',
            isDark: dark,
            trackHeight: widget.thickness,
            wavyAmplitude: widget.amplitude,
            onChanged: (value) => setState(() => position = value),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SettingsGroupCard(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Wrap(spacing: 8, runSpacing: 4, children: [
            for (final choice in PlayerSeekBar.styles)
              ChoiceChip(
                label: Text(choice.label),
                selected: draft == choice.id,
                onSelected: (_) => setState(() => draft = choice.id),
              ),
          ]),
        ),
      ]),
      if (draft == 'waveform')
        const Text('Decorative pattern only. No audio analysis.'),
      Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: accent),
          onPressed: draft == 'normal' ? null : () => setState(() => draft = 'normal'),
          child: const Text('Reset'),
        ),
        if (changed) ...[
          TextButton(
            style: TextButton.styleFrom(foregroundColor: accent),
            onPressed: () => setState(() => draft = widget.current),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: AppTheme.labelAccent(colors.surface, accent),
            ),
            onPressed: () => widget.onApply(draft),
            child: const Text('Apply'),
          ),
        ],
      ]),
    ]);
  }
}
