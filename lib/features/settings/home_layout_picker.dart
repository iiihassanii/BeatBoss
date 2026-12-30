import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/models/home_layout.dart';
import '../../core/models/models.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../home/widgets/home_feature.dart';

class HomeLayoutPicker extends StatefulWidget {
  const HomeLayoutPicker({super.key});
  @override
  State<HomeLayoutPicker> createState() => _HomeLayoutPickerState();
}

class _HomeLayoutPickerState extends State<HomeLayoutPicker> {
  HomeLayout? draft;
  AppUiStyle? style;
  bool saving = false;
  String? feedback;
  final sample = [
    Track(id: 'a', title: 'Evening Drive', artist: 'Studio Demo'),
    Track(id: 'b', title: 'First Light', artist: 'Horizon'),
    Track(id: 'c', title: 'After Rain', artist: 'River'),
    Track(id: 'd', title: 'North', artist: 'Studio Demo'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final current = settings.uiStyle;
    final layout = style == current ? draft ?? settings.homeLayout : settings.homeLayout;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    void select(HomeLayout next) => setState(() {
      style = current;
      draft = next;
      feedback = null;
    });
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'تخطيط الرئيسية' : 'Home layout')),
      body: SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final item in HomeLayout.values)
              ChoiceChip(
                label: Text(ar ? item.arabic : item.label),
                selected: item == layout,
                onSelected: saving ? null : (_) => select(item),
              ),
          ]),
          const SizedBox(height: 16),
          if (layout == HomeLayout.theme)
            Text(ar ? 'يستعيد ترتيب الصفحة الأصلي للثيم الحالي.'
                : 'Restores the original Home screen for this theme.')
          else ...[
            Text(ar ? 'معاينة أعلى الصفحة ببيانات تجريبية' : 'Preview · Sample music and counts'),
            const SizedBox(height: 12),
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              child: Padding(padding: const EdgeInsets.all(16),
                child: HomeFeature(layout: layout, tracks: sample,
                  playlists: 6, downloads: 48,
                  openTrack: (i) => setState(() => feedback = sample[i].title),
                  openDownloads: () => setState(() => feedback = ar ? 'التنزيلات' : 'Downloads'),
                  openTab: (_) => setState(() => feedback = ar ? 'المكتبة' : 'Library'),
                )),
            ),
            if (feedback != null)
              Semantics(liveRegion: true, child: Text('${ar ? 'معاينة' : 'Preview'} · $feedback')),
          ],
        ])),
        Padding(padding: const EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: saving ? null : () => select(HomeLayout.theme),
                child: Text(ar ? 'إعادة ضبط' : 'Reset')),
            FilledButton(
              onPressed: saving || layout == settings.homeLayout ? null : () async {
                if (settings.uiStyle != current) return;
                setState(() => saving = true);
                try {
                  await settings.setHomeLayout(layout);
                  if (context.mounted && settings.uiStyle == current) Navigator.maybePop(context);
                } finally {
                  if (mounted) setState(() => saving = false);
                }
              },
              child: Text(ar ? 'تطبيق' : 'Apply'),
            ),
          ])),
      ])),
    );
  }
}
