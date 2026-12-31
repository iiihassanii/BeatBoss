import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../core/utils/beatboss_haptics.dart';
import '../shared/beatboss_motion.dart';
import '../shared/mobile_dock.dart';
import '../../core/models/mobile_navigation.dart';

class MotionPage extends StatefulWidget {
  const MotionPage({super.key, required this.themeName});
  final String themeName;

  @override
  State<MotionPage> createState() => _MotionPageState();
}

class _MotionPageState extends State<MotionPage> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final reduced = BeatBossMotion.reduce(context);
    final haptics = BeatBossHaptics.isSupported;
    final global = ar ? 'كل الثيمات' : 'All themes';
    final scope = widget.themeName;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'الحركة والاهتزاز' : 'Motion & haptics')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SwitchListTile.adaptive(
            title: Text(ar ? 'تقليل الحركة' : 'Reduce motion'),
            subtitle: Text(reduced && !settings.reduceMotion
                ? (ar ? 'مفعّل من النظام' : 'Enabled by the system') : global),
            value: settings.reduceMotion,
            onChanged: settings.setReduceMotion,
          ),
          ListTile(
            title: Text(ar ? 'سرعة الحركة' : 'Motion speed'),
            subtitle: Text(scope),
          ),
          Wrap(spacing: 8, children: [
            for (final option in [
              (1.4, ar ? 'بطيئة' : 'Slow'),
              (1.0, ar ? 'عادية' : 'Default'),
              (0.7, ar ? 'سريعة' : 'Fast'),
            ])
              ChoiceChip(
                label: Text(option.$2),
                selected: settings.motionTempo == option.$1,
                onSelected: reduced ? null : (_) async {
                  await settings.setMotionTempo(option.$1);
                  if (mounted) setState(() => expanded = !expanded);
                },
              ),
          ]),
          const SizedBox(height: 12),
          MotionPress(
            child: FilledButton.tonalIcon(
              icon: AnimatedRotation(
                turns: expanded ? .5 : 0,
                duration: MotionScope.resolve(context, BeatBossMotion.cover),
                curve: BeatBossMotion.settle,
                child: Icon(Icons.album_outlined, color: scheme.onSecondaryContainer),
              ),
              label: Text(ar ? 'جرّب حركة الضغط' : 'Preview press'),
              onPressed: () => setState(() => expanded = !expanded),
            ),
          ),
          const Divider(height: 36),
          SwitchListTile.adaptive(
            title: Text(ar ? 'تقليل الشفافية' : 'Reduce transparency'),
            subtitle: Text(ar ? 'الإعدادات وشريط التنقل الزجاجي المخصص' :
                'Settings and the custom glass navigation bar'),
            value: settings.reduceTransparency,
            onChanged: settings.setReduceTransparency,
          ),
          ExcludeSemantics(child: IgnorePointer(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(colors: [
              scheme.primaryContainer, scheme.tertiary, scheme.secondaryContainer,
            ])),
            child: MobileDock(config: const MobileNavigation(style: DockStyle.glass),
                active: 0, onTap: (_) {}),
          ))),
          if (haptics) ...[
            const Divider(height: 36),
            SwitchListTile.adaptive(
              title: Text(ar ? 'الاهتزاز عند الضغط' : 'Haptic feedback'),
              subtitle: Text(global),
              value: settings.hapticFeedback,
              onChanged: settings.setHapticFeedback,
            ),
            ListTile(title: Text(ar ? 'قوة الاهتزاز' : 'Haptic strength'),
                subtitle: Text(scope)),
            Wrap(spacing: 8, children: [
              for (final option in [
                ('selection', ar ? 'نقرة' : 'Selection'),
                ('light', ar ? 'خفيف' : 'Light'),
                ('medium', ar ? 'متوسط' : 'Medium'),
                ('heavy', ar ? 'قوي' : 'Heavy'),
              ])
                ChoiceChip(
                  label: Text(option.$2),
                  selected: settings.hapticStrength == option.$1,
                  onSelected: !settings.hapticFeedback ? null : (_) async {
                    await settings.setHapticStrength(option.$1);
                    if (mounted) BeatBossHaptics.tap(settings);
                  },
                ),
            ]),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.vibration),
              label: Text(ar ? 'جرّب الاهتزاز' : 'Test haptic'),
              onPressed: settings.hapticFeedback
                  ? () => BeatBossHaptics.tap(settings) : null,
            ),
          ],
        ]),
      ),
    );
  }
}
