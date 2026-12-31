import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/mobile_navigation.dart';
import '../../core/models/start_page.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../shared/mobile_dock.dart';
import 'start_page_picker.dart';
import 'widgets/settings_kit.dart';

class NavigationPicker extends StatelessWidget {
  const NavigationPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    return _Editor(key: ValueKey(s.uiStyle), style: s.uiStyle, initial: s.mobileNavigation);
  }
}

class _Editor extends StatefulWidget {
  const _Editor({super.key, required this.style, required this.initial});
  final AppUiStyle style;
  final MobileNavigation initial;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late DockStyle style = widget.initial.style;
  late List<StartPage> tabs = [...widget.initial.tabs];
  late int icon = widget.initial.iconSize;
  late int label = widget.initial.labelSize;
  int active = 0;
  bool saving = false;

  void move(int index, int to) => setState(() {
    final item = tabs.removeAt(index);
    tabs.insert(to, item);
  });

  void reset() => setState(() {
    style = DockStyle.theme;
    tabs = [...StartPage.values];
    active = 0;
    icon = 24;
    label = 11;
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settings = context.watch<SettingsService>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final config = style == DockStyle.theme ? const MobileNavigation()
        : MobileNavigation(style: style, tabs: List.unmodifiable(tabs), iconSize: icon, labelSize: label);
    final hidden = StartPage.values.where((item) => !tabs.contains(item));
    final showLabels = style != DockStyle.icons && style != DockStyle.minimal;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'شريط التنقل' : 'Navigation bar')),
      body: SafeArea(child: Column(children: [
        if (style != DockStyle.theme)
          MobileDock(config: config, active: active,
              onTap: (tab) => setState(() => active = tab)),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(style == DockStyle.theme
              ? (ar ? 'يستخدم شريط الثيم الأصلي.' : 'Uses the original bar for this theme.')
              : (ar ? 'جرّب التبويبات أعلاه بدون مغادرة المعاينة.'
                  : 'Tap a tab above to try it without leaving the preview.')),
          const SizedBox(height: 4),
          SettingsSectionHeader(ar ? 'النمط' : 'Style'),
          SettingsGroupCard(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Wrap(spacing: 8, runSpacing: 4, children: [
                for (final item in DockStyle.values)
                  ChoiceChip(
                      label: Text(ar ? item.ar : item.label),
                      selected: style == item,
                      onSelected: saving
                          ? null
                          : (_) => setState(() => style = item)),
              ]),
            ),
          ]),
          if (style != DockStyle.theme) ...[
            SettingsSectionHeader(ar ? 'التبويبات' : 'Tabs'),
            SettingsGroupCard(children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 6, 2),
                  child: Row(children: [
                    Expanded(child: Text(startPageName(tabs[i], s))),
                    if (tabs[i] != StartPage.home && tabs[i] != StartPage.settings)
                      IconButton(
                          icon: const Icon(Icons.visibility_off_outlined),
                          tooltip:
                              '${ar ? "إخفاء" : "Hide"} ${startPageName(tabs[i], s)}',
                          onPressed: saving
                              ? null
                              : () => setState(() {
                                    if (active == tabs[i].screen) active = 0;
                                    tabs.removeAt(i);
                                  })),
                    IconButton(
                        icon: const Icon(Icons.arrow_upward),
                        tooltip:
                            '${startPageName(tabs[i], s)} · ${ar ? "نقل لأعلى" : "Move earlier"}',
                        onPressed: saving || i == 0 ? null : () => move(i, i - 1)),
                    IconButton(
                        icon: const Icon(Icons.arrow_downward),
                        tooltip:
                            '${startPageName(tabs[i], s)} · ${ar ? "نقل لأسفل" : "Move later"}',
                        onPressed: saving || i == tabs.length - 1
                            ? null
                            : () => move(i, i + 1)),
                  ]),
                ),
              for (final page in hidden)
                ListTile(
                    leading: const Icon(Icons.add_circle_outline),
                    title: Text(startPageName(page, s)),
                    onTap: saving ? null : () => setState(() => tabs.add(page))),
            ]),
            if (!tabs.contains(settings.startPage))
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                child: Text(ar
                    ? 'سيبدأ التطبيق بالرئيسية لأن صفحة البداية مخفية.'
                    : 'Home will open because your start page is hidden.'),
              ),
            SettingsSectionHeader(ar ? 'الحجم' : 'Size'),
            SettingsGroupCard(children: [
              SettingsSliderRow(
                label: ar ? 'حجم الأيقونات' : 'Icon size',
                reading: '$icon',
                icon: Icons.apps_rounded,
                child: Slider(
                    value: icon.toDouble(),
                    min: 20,
                    max: 30,
                    divisions: 10,
                    onChanged: saving
                        ? null
                        : (v) => setState(() => icon = v.round())),
              ),
              if (showLabels)
                SettingsSliderRow(
                  label: ar ? 'حجم العناوين' : 'Label size',
                  reading: '$label',
                  icon: Icons.text_fields_rounded,
                  child: Slider(
                      value: label.toDouble(),
                      min: 10,
                      max: 14,
                      divisions: 4,
                      onChanged: saving
                          ? null
                          : (v) => setState(() => label = v.round())),
                ),
            ]),
          ],
        ])),
        Padding(padding: const EdgeInsets.all(16), child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: saving ? null : reset, child: Text(ar ? 'إعادة ضبط' : 'Reset')),
            FilledButton(
              onPressed: saving || config.encoded == widget.initial.encoded ? null : () async {
                if (widget.style != settings.uiStyle) return;
                setState(() => saving = true);
                try {
                  await settings.setMobileNavigation(config);
                  if (context.mounted && widget.style == settings.uiStyle) Navigator.maybePop(context);
                } finally {
                  if (mounted) setState(() => saving = false);
                }
              }, child: Text(ar ? 'تطبيق' : 'Apply')),
          ],
        )),
      ])),
    );
  }
}
