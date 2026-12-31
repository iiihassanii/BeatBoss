import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import 'appearance_gallery.dart';
import 'widgets/settings_kit.dart';

class StyleResetPage extends StatefulWidget {
  const StyleResetPage({super.key});

  @override
  State<StyleResetPage> createState() => _StyleResetPageState();
}

class _StyleResetPageState extends State<StyleResetPage> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final style = settings.uiStyle;
    final name = styleName(AppStrings.of(context), style);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final reset = ar ? 'استعادة الإعدادات الافتراضية' : 'Restore defaults';
    final detail = ar
        ? 'سيُحذف تخصيص القسم المحدد في $name فقط. ستبقى الأغاني والتنزيلات والإعدادات العامة والثيمات الأخرى كما هي.'
        : 'This removes your customizations for the selected section in $name only. Songs, downloads, global settings and other themes stay unchanged.';
    Future<void> confirm(String id, String title) async {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$name · $title'),
          content: Text(detail),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(reset)),
          ],
        ),
      );
      if (!mounted || accepted != true || busy) return;
      setState(() => busy = true);
      bool ok = false;
      try {
        ok = await settings.resetStyleSection(style, id);
      } catch (_) {
        ok = false;
      }
      if (!mounted) return;
      setState(() => busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok
          ? (ar ? 'تمت الاستعادة · $title' : 'Defaults restored · $title')
          : (ar ? 'تعذّرت الاستعادة' : 'Could not restore defaults'))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(reset)),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text(detail),
        const SizedBox(height: 18),
        SettingsSectionHeader(ar ? 'الأقسام' : 'Sections'),
        SettingsGroupCard(children: [
          for (final item in [
            ('home', ar ? 'الرئيسية والتنقل' : 'Home & navigation', Icons.home_outlined),
            ('library', ar ? 'المكتبة والبحث وطابور التشغيل' : 'Library, search & queue',
                Icons.library_music_outlined),
            ('player', ar ? 'المشغّل وأزرار التحكم' : 'Player & controls',
                Icons.play_circle_outline),
            ('lyrics', ar ? 'عرض الكلمات' : 'Lyrics display', Icons.lyrics_outlined),
            ('motion', ar ? 'سرعة الحركة وقوة الاهتزاز' : 'Motion speed & haptic strength',
                Icons.motion_photos_on_outlined),
          ])
            SettingsRow(
              key: ValueKey('reset-${item.$1}'),
              icon: item.$3,
              label: item.$2,
              trailing: const Icon(Icons.restore_rounded, size: 20),
              onTap: busy ? null : () => confirm(item.$1, item.$2),
            ),
        ]),
        const SizedBox(height: 18),
        SettingsSectionHeader(ar ? 'هذا الثيم بالكامل' : 'This whole theme'),
        SettingsGroupCard(children: [
          SettingsRow(
            key: const ValueKey('reset-all'),
            icon: Icons.restart_alt_rounded,
            label: ar
                ? 'كل تخصيصات هذا الثيم'
                : 'All appearance settings for this theme',
            subtitle: ar
                ? 'يبقى كل ثيم آخر كما هو.'
                : 'Every other theme stays as it is.',
            trailing: const Icon(Icons.restore_rounded, size: 20),
            onTap: busy ? null : () => confirm('all', ar ? 'كل تخصيصات هذا الثيم'
                : 'All appearance settings for this theme'),
          ),
        ]),
      ])),
    );
  }
}
