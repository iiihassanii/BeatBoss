import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/start_page.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/settings_kit.dart';

String startPageName(StartPage page, AppStrings s) => switch (page) {
  StartPage.home => s.home,
  StartPage.library => s.library,
  StartPage.search => s.search,
  StartPage.settings => s.settings,
};

class StartPagePicker extends StatefulWidget {
  const StartPagePicker({super.key});

  @override
  State<StartPagePicker> createState() => _StartPagePickerState();
}

class _StartPagePickerState extends State<StartPagePicker> {
  StartPage? draft;
  AppUiStyle? style;
  bool saving = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final currentStyle = settings.uiStyle;
    final selected = style == currentStyle ? draft ?? settings.startPage : settings.startPage;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final accent = AppTheme.labelAccent(scheme.primary, scheme.surface);
    void choose(StartPage page) => setState(() {
      style = currentStyle;
      draft = page;
    });
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'صفحة البداية' : 'Start page')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
        Text(ar ? 'اختر الصفحة التي تفتح عند تشغيل التطبيق بهذا الثيم.'
            : 'Choose where BeatBoss opens next time you launch it with this theme.'),
        const SizedBox(height: 20),
        SettingsGroupCard(children: [
          for (final page in settings.mobileNavigation.tabs)
            SettingsRow(
              key: ValueKey('start-${page.id}'),
              label: startPageName(page, s),
              icon: switch (page) {
                StartPage.home => Icons.home_rounded,
                StartPage.library => Icons.library_music_rounded,
                StartPage.search => Icons.search_rounded,
                StartPage.settings => Icons.settings_rounded,
              },
              iconColor: page == selected ? accent : null,
              trailing: Icon(
                  page == selected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  size: 22,
                  color: page == selected
                      ? accent
                      : scheme.onSurfaceVariant),
              onTap: saving ? null : () => choose(page),
            ),
        ]),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(onPressed: saving ? null : () => choose(StartPage.home),
              child: Text(ar ? 'إعادة ضبط' : 'Reset')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: accent,
              foregroundColor: AppTheme.labelAccent(scheme.surface, accent),
              minimumSize: const Size(100, 48)),
            onPressed: saving || selected == settings.startPage ? null : () async {
              if (settings.uiStyle != currentStyle) return;
              setState(() => saving = true);
              try {
                await settings.setStartPage(selected);
                if (context.mounted && settings.uiStyle == currentStyle) {
                  Navigator.maybePop(context);
                }
              } finally {
                if (mounted) setState(() => saving = false);
              }
            },
            child: Text(ar ? 'تطبيق' : 'Apply'),
          ),
        ]),
      ])),
    );
  }
}
