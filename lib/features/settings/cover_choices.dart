import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/settings_service.dart';
import '../shared/cover_frame.dart';
import '../shared/media_card.dart';
import 'widgets/settings_kit.dart';

class CoverChoices extends StatefulWidget {
  static Future<void> edit(BuildContext context, SettingsService settings) async {
    final style = settings.uiStyle;
    final choice = await showDialog<double>(
      context: context,
      builder: (_) => CoverChoices(
        style: style,
        selected: settings.cardRadius,
      ),
    );
    if (context.mounted && choice != null && settings.uiStyle == style) {
      await settings.setCardRadius(choice);
    }
  }

  const CoverChoices({super.key, required this.style, required this.selected});

  final AppUiStyle style;
  final double selected;

  @override
  State<CoverChoices> createState() => _CoverChoicesState();
}

class _CoverChoicesState extends State<CoverChoices> {
  late double choice = widget.selected;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final sample = Directionality.of(context) == TextDirection.rtl
        ? 'آخر الليل'
        : 'After midnight';
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      backgroundColor: colors.surface.withValues(alpha: 1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      title: Text(s.cardCornerRadius),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IgnorePointer(
            child: MediaCard(
              key: const ValueKey('cover-draft'),
              title: sample,
              subtitle: 'BeatBoss',
              previewRadius: choice,
            ),
          ),
          const SizedBox(height: 14),
          SettingsGroupCard(children: [
          for (final option in [(4.0, s.sharp), (12.0, s.defaultLabel), (20.0, s.soft)])
            Semantics(
              selected: choice == option.$1,
              button: true,
              child: Material(
                color: choice == option.$1
                    ? colors.primary.withValues(alpha: 0.10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(widget.style.defaultCoverRadius),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('cover-choice-${option.$1}'),
                  onTap: () => setState(() => choice = option.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(children: [
                      SizedBox.square(
                        dimension: 44,
                        child: CoverFrame(
                          style: widget.style,
                          preference: option.$1,
                          child: CoverArt(
                            seed: sample, imageUrl: null, iconSize: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(option.$2)),
                      const SizedBox(width: 8),
                      Icon(choice == option.$1
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      actions: [
        IconButton(
          key: const ValueKey('cover-reset'),
          tooltip: s.reset,
          onPressed: choice == 12 ? null : () => setState(() => choice = 12),
          icon: const Icon(Icons.restart_alt_rounded),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          key: const ValueKey('cover-apply'),
          onPressed: () => Navigator.pop(context, choice),
          child: Text(s.apply),
        ),
      ],
    );
  }
}
