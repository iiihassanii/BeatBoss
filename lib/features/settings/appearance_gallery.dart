import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../shared/quick_pick_tile.dart';

String styleName(AppStrings s, AppUiStyle style) => switch (style) {
      AppUiStyle.beatboss => s.uiThemeBeatboss,
      AppUiStyle.aurora => s.uiThemeAurora,
      AppUiStyle.mornye => s.uiThemeMornye,
      AppUiStyle.monolith => s.uiThemeMonolith,
      AppUiStyle.liquid => s.uiThemeLiquid,
      AppUiStyle.nightGlow => s.uiThemeNightGlow,
      AppUiStyle.outlinePop => s.uiThemeOutlinePop,
    };

class AppearanceGallery extends StatefulWidget {
  const AppearanceGallery({super.key});

  @override
  State<AppearanceGallery> createState() => _AppearanceGalleryState();
}

class _AppearanceGalleryState extends State<AppearanceGallery> {
  AppUiStyle? draft;
  bool saving = false;

  Future<void> apply(AppUiStyle style) async {
    setState(() => saving = true);
    try {
      await context.read<SettingsService>().setUiStyle(style);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(Localizations.localeOf(context).languageCode == 'ar'
            ? 'تعذّر حفظ الثيم'
            : 'Could not save the theme'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final s = AppStrings.of(context);
    final selected = draft ?? settings.uiStyle;
    final dark = settings.isDarkMode;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(s.uiTheme)),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: AppUiStyle.values.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final style = AppUiStyle.values[index];
            final accent = Color(settings.accentForStyle(style));
            final theme = dark
                ? AppTheme.buildDarkTheme(
                    uiStyle: style, accent: accent, fontFamily: settings.fontFamily)
                : AppTheme.buildLightTheme(
                    uiStyle: style, accent: accent, fontFamily: settings.fontFamily);
            final name = styleName(s, style);
            final radius = BorderRadius.circular(style == AppUiStyle.monolith ? 0 : 22);
            return Semantics(
              label: name,
              button: true,
              selected: style == selected,
              child: Theme(
                data: theme,
                child: Material(
                  color: AppTheme.shellBackground(dark, style, accent),
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: BorderSide(
                      color: style == selected ? accent : theme.dividerColor,
                      width: style == selected ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('preview-${style.name}'),
                    onTap: saving ? null : () => setState(() => draft = style),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(children: [
                              Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
                              Icon(
                                style == selected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: theme.colorScheme.onSurface,
                              ),
                            ]),
                            const SizedBox(height: 12),
                            IgnorePointer(
                              child: QuickPickTile(
                                previewStyle: style,
                                title: arabic ? 'آخر الليل' : 'After midnight',
                                playing: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: saving || selected == settings.uiStyle
                  ? null
                  : () => apply(selected),
              child: Text(s.apply),
            ),
          ],
        ),
      ),
    );
  }
}
