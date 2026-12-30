import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/offline_layout.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/widgets/home_playlists.dart';

class HomeDownloadsPage extends StatelessWidget {
  const HomeDownloadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return _Draft(key: ValueKey(settings.uiStyle), style: settings.uiStyle,
        small: settings.smallOfflineCards, saved: settings.offlineLayout);
  }
}

class _Draft extends StatefulWidget {
  const _Draft({super.key, required this.style, required this.small, required this.saved});
  final bool small;
  final AppUiStyle style;
  final OfflineLayout saved;

  @override
  State<_Draft> createState() => _DraftState();
}

class _DraftState extends State<_Draft> {
  late OfflineLayout choice = widget.saved;
  late bool small = widget.small;
  bool saving = false;

  Future<void> apply() async {
    final settings = context.read<SettingsService>();
    if (saving || settings.uiStyle != widget.style) return;
    setState(() => saving = true);
    try {
      await settings.setOfflineLayout(choice, small: small);
      if (mounted && settings.uiStyle == widget.style) Navigator.maybePop(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'تنزيلات الرئيسية' : 'Downloads on Home')),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final option in OfflineLayout.values)
              ChoiceChip(
                key: ValueKey('layout-${option.id}'),
                label: Text(ar ? option.arabic : option.label),
                selected: choice == option,
                onSelected: saving ? null : (_) => setState(() => choice = option),
              ),
          ]),
          if (choice != OfflineLayout.hidden)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: small,
              title: Text(ar ? 'بطاقات صغيرة' : 'Compact cards'),
              onChanged: saving ? null : (value) => setState(() => small = value),
            ),
          const SizedBox(height: 8),
          Text(ar ? 'معاينة بمحتوى تجريبي' : 'Preview with sample music',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Color.alphaBlend(accent.withValues(alpha: .06), colors.surface),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: choice == OfflineLayout.hidden
                  ? Padding(padding: const EdgeInsets.only(top: 20),
                      child: Text(ar ? 'لن تظهر التنزيلات في الرئيسية.'
                          : 'Neither section will appear on Home.'))
                  : ExcludeFocus(child: IgnorePointer(
                      child: LayoutBuilder(builder: (context, bounds) {
                        final section = HomeOfflineSection(preview: choice, previewSmall: small);
                        final both = choice == OfflineLayout.songsFirst ||
                            choice == OfflineLayout.groupsFirst;
                        if (!both || MediaQuery.textScalerOf(context).scale(16) > 18) {
                          return section;
                        }
                        return FittedBox(
                          alignment: AlignmentDirectional.topStart,
                          fit: BoxFit.scaleDown,
                          child: SizedBox(width: bounds.maxWidth * 1.48, child: section),
                        );
                      }),
                    )),
            ),
          ),
          const SizedBox(height: 12),
          Text(ar ? 'يخص هذا الثيم فقط. تبقى الملفات في التنزيلات.'
              : 'Only this theme changes. All files stay in Downloads.'),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: saving ? null :
                () => setState(() { choice = OfflineLayout.groupsFirst; small = false; }),
                child: Text(ar ? 'إعادة ضبط' : 'Reset')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: accent,
                foregroundColor: AppTheme.labelAccent(colors.surface, accent),
                minimumSize: const Size(100, 48)),
              onPressed: saving || (choice == widget.saved && small == widget.small) ? null : apply,
              child: Text(ar ? 'تطبيق' : 'Apply'),
            ),
          ])),
      ])),
    );
  }
}
