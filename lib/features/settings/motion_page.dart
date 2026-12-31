import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../core/utils/beatboss_haptics.dart';
import '../shared/beatboss_motion.dart';
import '../shared/mobile_dock.dart';
import '../../core/models/mobile_navigation.dart';
import 'widgets/settings_kit.dart';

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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            SettingsSectionHeader(ar ? 'الحركة' : 'Motion'),
            SettingsGroupCard(children: [
              SettingsSwitchRow(
                label: ar ? 'تقليل الحركة' : 'Reduce motion',
                subtitle: reduced && !settings.reduceMotion
                    ? (ar ? 'مفعّل من النظام' : 'Enabled by the system')
                    : global,
                icon: Icons.slow_motion_video_rounded,
                value: settings.reduceMotion,
                onChanged: settings.setReduceMotion,
              ),
              SettingsSliderRow(
                label: ar ? 'سرعة الحركة' : 'Motion speed',
                reading: switch (settings.motionTempo) {
                  1.4 => ar ? 'بطيئة' : 'Slow',
                  0.7 => ar ? 'سريعة' : 'Fast',
                  _ => ar ? 'عادية' : 'Default',
                },
                icon: Icons.speed_rounded,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(spacing: 8, children: [
                      for (final option in [
                        (1.4, ar ? 'بطيئة' : 'Slow'),
                        (1.0, ar ? 'عادية' : 'Default'),
                        (0.7, ar ? 'سريعة' : 'Fast'),
                      ])
                        ChoiceChip(
                          label: Text(option.$2),
                          selected: settings.motionTempo == option.$1,
                          onSelected: reduced
                              ? null
                              : (_) async {
                                  await settings.setMotionTempo(option.$1);
                                  if (mounted) {
                                    setState(() => expanded = !expanded);
                                  }
                                },
                        ),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: MotionPress(
                        child: FilledButton.tonalIcon(
                          icon: AnimatedRotation(
                            turns: expanded ? .5 : 0,
                            duration: MotionScope.resolve(
                                context, BeatBossMotion.cover),
                            curve: BeatBossMotion.settle,
                            child: Icon(Icons.album_outlined,
                                color: scheme.onSecondaryContainer),
                          ),
                          label: Text(ar ? 'جرّب حركة الضغط' : 'Preview press'),
                          onPressed: () => setState(() => expanded = !expanded),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
            SettingsSectionHeader(ar ? 'الشفافية' : 'Transparency'),
            SettingsGroupCard(children: [
              SettingsSwitchRow(
                label: ar ? 'تقليل الشفافية' : 'Reduce transparency',
                subtitle: ar
                    ? 'الإعدادات وشريط التنقل الزجاجي المخصص'
                    : 'Settings and the custom glass navigation bar',
                icon: Icons.layers_rounded,
                value: settings.reduceTransparency,
                onChanged: settings.setReduceTransparency,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            scheme.primaryContainer,
                            scheme.tertiary,
                            scheme.secondaryContainer,
                          ]),
                        ),
                        child: MobileDock(
                            config: const MobileNavigation(style: DockStyle.glass),
                            active: 0,
                            onTap: (_) {}),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
            if (haptics) ...[
              SettingsSectionHeader(ar ? 'الاهتزاز' : 'Haptics'),
              SettingsGroupCard(children: [
                SettingsSwitchRow(
                  label: ar ? 'الاهتزاز عند الضغط' : 'Haptic feedback',
                  subtitle: global,
                  icon: Icons.vibration_rounded,
                  value: settings.hapticFeedback,
                  onChanged: settings.setHapticFeedback,
                ),
                SettingsSliderRow(
                  label: ar ? 'قوة الاهتزاز' : 'Haptic strength',
                  reading: switch (settings.hapticStrength) {
                    'selection' => ar ? 'نقرة' : 'Selection',
                    'light' => ar ? 'خفيف' : 'Light',
                    'heavy' => ar ? 'قوي' : 'Heavy',
                    _ => ar ? 'متوسط' : 'Medium',
                  },
                  icon: Icons.tune_rounded,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Wrap(spacing: 8, children: [
                        for (final option in [
                          ('selection', ar ? 'نقرة' : 'Selection'),
                          ('light', ar ? 'خفيف' : 'Light'),
                          ('medium', ar ? 'متوسط' : 'Medium'),
                          ('heavy', ar ? 'قوي' : 'Heavy'),
                        ])
                          ChoiceChip(
                            label: Text(option.$2),
                            selected: settings.hapticStrength == option.$1,
                            onSelected: !settings.hapticFeedback
                                ? null
                                : (_) async {
                                    await settings
                                        .setHapticStrength(option.$1);
                                    if (mounted) {
                                      BeatBossHaptics.tap(settings);
                                    }
                                  },
                          ),
                      ]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.vibration),
                      label: Text(ar ? 'جرّب الاهتزاز' : 'Test haptic'),
                      onPressed: settings.hapticFeedback
                          ? () => BeatBossHaptics.tap(settings)
                          : null,
                    ),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}
