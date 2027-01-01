import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/style_registry.dart';
import '../shared/quick_pick_tile.dart';
import '../shared/media_card.dart';
import '../player/widgets/mini_strip.dart';
import '../../core/models/mini_player_design.dart';
import '../../core/models/models.dart' show Track;

String styleName(AppStrings s, AppUiStyle style) => switch (style) {
      AppUiStyle.beatboss => s.uiThemeBeatboss,
      AppUiStyle.aurora => s.uiThemeAurora,
      AppUiStyle.mornye => s.uiThemeMornye,
      AppUiStyle.monolith => s.uiThemeMonolith,
      AppUiStyle.liquid => s.uiThemeLiquid,
      AppUiStyle.nightGlow => s.uiThemeNightGlow,
      AppUiStyle.outlinePop => s.uiThemeOutlinePop,
      AppUiStyle.retroAnalog => s.uiThemeRetroAnalog,
      AppUiStyle.cyberpunk => s.uiThemeCyberpunk,
      AppUiStyle.amoledBlack => s.uiThemeAmoledBlack,
      AppUiStyle.monochrome => s.uiThemeMonochrome,
      AppUiStyle.softTouch => s.uiThemeSoftTouch,
      AppUiStyle.soft3d => s.uiThemeSoft3d,
    };

/// One line of what the identity actually looks like. The four styles that
/// predate this copy return an empty string so the tile keeps its old height.
String styleSubtitle(AppStrings s, AppUiStyle style) => switch (style) {
      AppUiStyle.beatboss => s.uiThemeBeatbossSub,
      AppUiStyle.aurora => s.uiThemeAuroraSub,
      AppUiStyle.mornye => s.uiThemeMornyeSub,
      AppUiStyle.retroAnalog => s.uiThemeRetroAnalogSub,
      AppUiStyle.cyberpunk => s.uiThemeCyberpunkSub,
      AppUiStyle.amoledBlack => s.uiThemeAmoledBlackSub,
      AppUiStyle.monochrome => s.uiThemeMonochromeSub,
      AppUiStyle.softTouch => s.uiThemeSoftTouchSub,
      AppUiStyle.soft3d => s.uiThemeSoft3dSub,
      AppUiStyle.monolith ||
      AppUiStyle.liquid ||
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop =>
        '',
    };

/// Corner radius of the preview card, taken from the identity's own geometry so
/// the list itself shows how sharp or round the theme is.
double styleCardRadius(AppUiStyle style) => switch (style) {
      AppUiStyle.monolith => 0,
      AppUiStyle.cyberpunk => 8,
      AppUiStyle.retroAnalog || AppUiStyle.monochrome => 10,
      _ => 22,
    };

class AppearanceGallery extends StatefulWidget {
  const AppearanceGallery({super.key});

  @override
  State<AppearanceGallery> createState() => _AppearanceGalleryState();
}

class _AppearanceGalleryState extends State<AppearanceGallery> {
  AppUiStyle? draft;
  bool saving = false;

  /// Which appearance the tiles are drawn in. Null follows the app, so opening
  /// the picker looks exactly like the screen the user came from. The toggle
  /// only changes the preview; it never changes the saved appearance.
  bool? previewDark;

  Future<void> apply(AppUiStyle style) async {
    if (!StyleRegistry.isSelectable(style)) return;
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
    final dark = previewDark ?? settings.isDarkMode;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(
        title: Text(s.uiTheme),
        actions: [
          // Inspect every identity in both appearances without leaving the
          // picker: the tiles rebuild from the same builders the app uses.
          IconButton(
            key: const ValueKey('preview-appearance-dark'),
            tooltip: s.darkMode,
            isSelected: dark,
            icon: const Icon(Icons.dark_mode_outlined),
            selectedIcon: const Icon(Icons.dark_mode),
            onPressed: saving ? null : () => setState(() => previewDark = true),
          ),
          IconButton(
            key: const ValueKey('preview-appearance-light'),
            tooltip: s.lightLabel,
            isSelected: !dark,
            icon: const Icon(Icons.light_mode_outlined),
            selectedIcon: const Icon(Icons.light_mode),
            onPressed:
                saving ? null : () => setState(() => previewDark = false),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: AppUiStyle.values.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final style = AppUiStyle.values[index];
            final ready = StyleRegistry.isSelectable(style);
            final accent = Color(settings.accentForStyle(style));
            final theme = dark
                ? AppTheme.buildDarkTheme(
                    uiStyle: style,
                    accent: accent,
                    fontFamily: settings.fontFamily)
                : AppTheme.buildLightTheme(
                    uiStyle: style,
                    accent: accent,
                    fontFamily: settings.fontFamily);
            final name = styleName(s, style);
            final subtitle = styleSubtitle(s, style);
            final radius = BorderRadius.circular(styleCardRadius(style));
            return Semantics(
              label: subtitle.isEmpty ? name : '$name. $subtitle',
              button: ready,
              enabled: ready,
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
                    onTap: saving || !ready
                        ? null
                        : () => setState(() => draft = style),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: theme.textTheme.titleMedium),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(
                                                  alpha: ready ? .7 : .5),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!ready)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                      start: 8),
                                  child: Text(
                                    s.uiThemePending,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: .7),
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  style == selected
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: theme.colorScheme.onSurface,
                                ),
                            ]),
                            const SizedBox(height: 12),
                            Opacity(
                              opacity: ready ? 1 : .45,
                              child: IgnorePointer(
                                child: QuickPickTile(
                                  previewStyle: style,
                                  title:
                                      arabic ? 'آخر الليل' : 'After midnight',
                                  playing: true,
                                ),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Screen readers hear which identity is being previewed without
            // the preview being applied. Sighted users see the same line.
            Semantics(
              liveRegion: true,
              container: true,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 4),
                child: Text(
                  '${s.uiTheme}: ${styleName(s, selected)}',
                  key: const ValueKey('preview-status'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(arabic ? 'معاينة' : 'Preview'),
                  onPressed: saving ? null : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _ThemeSample(
                        style: selected, settings: settings, dark: dark),
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: saving || selected == settings.uiStyle
                      ? null
                      : () => apply(selected),
                  child: Text(s.apply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A separate, read-only look at real controls in the candidate palette.
/// Isolate all sample interactions from the app's playback model.
class _ThemeSample extends StatefulWidget {
  const _ThemeSample({required this.style, required this.dark, required this.settings});
  final AppUiStyle style;
  final bool dark;
  final SettingsService settings;

  @override
  State<_ThemeSample> createState() => _ThemeSampleState();
}

class _ThemeSampleState extends State<_ThemeSample> {
  late bool dark = widget.dark;
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final style = widget.style;
    final profile = settings.galleryProfile(style);
    final accent = Color(settings.accentForStyle(style));
    final theme = dark
        ? AppTheme.buildDarkTheme(uiStyle: style, accent: accent, fontFamily: settings.fontFamily)
        : AppTheme.buildLightTheme(uiStyle: style, accent: accent, fontFamily: settings.fontFamily);
    final s = AppStrings.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final tracks = [
      Track(id: 'sample-a', title: ar ? 'آخر الليل' : 'After midnight',
          artist: ar ? 'موج' : 'Wave'),
      Track(id: 'sample-b', title: ar ? 'صباح هادئ' : 'Slow morning',
          artist: ar ? 'نسمات' : 'Breeze'),
    ];
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(title, style: theme.textTheme.titleLarge),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: AppTheme.shellBackground(dark, style, accent),
        appBar: AppBar(
          title: Text(styleName(s, style), overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: dark ? s.lightLabel : s.darkMode,
              icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              onPressed: () => setState(() => dark = !dark),
            ),
          ],
        ),
        body: SafeArea(child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text(ar ? 'معاينة بعينات محلية. اختر أغنية لتغيير المثال فقط.'
                : 'Local samples. Choose a song to update this preview only.',
                style: theme.textTheme.bodyMedium),
            heading(s.quickPicks),
            for (var i = 0; i < tracks.length; i++)
              Padding(padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(selected: selected == i, child: QuickPickTile(
                  title: tracks[i].title, previewStyle: style, playing: selected == i,
                  onTap: () => setState(() => selected = i),
                )),
              ),
            heading(s.library),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < tracks.length; i++) ...[
                if (i != 0) const SizedBox(width: 16),
                Expanded(child: MediaCard(
                  title: tracks[i].title, subtitle: tracks[i].artist,
                  previewStyle: style, previewRadius: profile.radius,
                  onTap: () => setState(() => selected = i),
                )),
              ],
            ]),
            heading(profile.mini == null
                ? (ar ? 'مثال للمشغّل العائم' : 'Floating player example')
                : (ar ? 'المشغّل المصغّر' : 'Mini Player')),
            Semantics(
              liveRegion: true,
              label: '${tracks[selected].title} · ${tracks[selected].artist}',
              excludeSemantics: true,
              child: ExcludeFocus(child: IgnorePointer(child: MiniStrip(
                design: profile.mini ?? MiniPlayerDesign.floating,
                track: tracks[selected], vinyl: profile.vinyl,
              ))),
            ),
            const SizedBox(height: 16),
          ]),
        ))),
      ),
    );
  }
}
