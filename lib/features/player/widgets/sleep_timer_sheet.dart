import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_theme.dart';

/// Compact Sleep Timer icon button with an active countdown/indicator state.
class SleepTimerButton extends StatelessWidget {
  final Color? color;
  final double size;

  const SleepTimerButton({
    super.key,
    this.color,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    final active =
        context.select<AudioPlayerService, bool>((p) => p.isSleepTimerActive);
    return IconButton(
      icon: Icon(
        active ? Icons.bedtime_rounded : Icons.bedtime_outlined,
        size: size,
        color: active ? AppTheme.primaryGreen : color,
      ),
      tooltip: AppStrings.of(context).sleepTimer,
      onPressed: () => showSleepTimerSheet(context),
    );
  }
}

/// Opens the Sleep Timer modal sheet for choosing a countdown or end-of-track.
Future<void> showSleepTimerSheet(BuildContext context) {
  final isLiquid =
      context.read<SettingsService>().uiStyle == AppUiStyle.liquid;
  if (isLiquid) {
    return GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => const Material(
        type: MaterialType.transparency,
        child: _SleepTimerSheetBody(isLiquid: true),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _SleepTimerSheetBody(isLiquid: false),
  );
}

class _SleepTimerSheetBody extends StatefulWidget {
  final bool isLiquid;
  const _SleepTimerSheetBody({required this.isLiquid});

  @override
  State<_SleepTimerSheetBody> createState() => _SleepTimerSheetBodyState();
}

class _SleepTimerSheetBodyState extends State<_SleepTimerSheetBody> {
  bool _fade = true;

  void _start(int minutes) {
    final bitPerfect = context.read<SettingsService>().bitPerfectMode;
    context.read<AudioPlayerService>().startSleepCountdown(
      Duration(minutes: minutes),
      fade: _fade && !bitPerfect,
    );
    Navigator.pop(context);
  }

  Future<void> _custom(bool ar) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _MinutesDialog(ar: ar),
    );
    if (mounted && minutes != null) _start(minutes);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final player = context.read<AudioPlayerService>();
    final rem = context.select<AudioPlayerService, Duration?>(
        (p) => p.sleepTimerRemaining);
    final endOfTrack = context.select<AudioPlayerService, bool>(
        (p) => p.sleepAfterCurrentTrack);
    final bitPerfect = context.select<SettingsService, bool>(
        (settings) => settings.bitPerfectMode);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final endOfQueue = context.select<AudioPlayerService, bool>((p) => p.sleepAfterQueue);
    final canArm = context.select<AudioPlayerService, bool>((p) => p.internalQueue.isNotEmpty);
    final queueLabel = ar ? 'عند نهاية الطابور' : 'End of queue';
    final active = rem != null || endOfTrack || endOfQueue;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Icon(CupertinoIcons.moon_zzz_fill, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Semantics(
                  header: true,
                  child: Text(s.sleepTimer, style: theme.textTheme.titleLarge),
                )),
                const CloseButton(),
              ]),
              if (active) ...[
                Text(
                  endOfQueue ? queueLabel : (rem == null ? s.endOfTrack : _fmt(rem)),
                  style: theme.textTheme.headlineSmall?.copyWith(color: accent),
                  textDirection: rem == null ? null : TextDirection.ltr,
                ),
                TextButton.icon(
                  icon: const Icon(CupertinoIcons.xmark_circle),
                  label: Text(s.cancelTimer),
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: () {
                    player.cancelSleepTimer();
                    Navigator.pop(context);
                  },
                ),
                const Divider(),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(ar ? 'خفض تدريجي للمؤقت الجديد' : 'Fade new countdown'),
                subtitle: Text(bitPerfect
                    ? (ar ? 'غير متاح في وضع Bit-perfect' : 'Unavailable in bit-perfect mode')
                    : (ar ? 'ينخفض الصوت في آخر ١٠ ثوانٍ من المدة المحددة.'
                          : 'Lowers volume during the final 10 seconds of timed presets and custom durations.')),
                value: !bitPerfect && _fade,
                onChanged: bitPerfect ? null : (v) => setState(() => _fade = v),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in const [5, 10, 15, 30, 45, 60, 90])
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(84, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(widget.isLiquid ? 24 : 12),
                        ),
                      ),
                      onPressed: () => _start(minutes),
                      child: Text(ar
                          ? '$minutes ${minutes <= 10 ? 'دقائق' : 'دقيقة'}'
                          : '$minutes minutes'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(CupertinoIcons.timer),
                title: Text(ar ? 'تحديد عدد الدقائق' : 'Custom minutes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _custom(ar),
              ),
              ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.queue_music_rounded),
              title: Text(queueLabel),
              subtitle: Text(ar
                  ? 'يوقف التكرار والإضافة التلقائية مؤقتاً حتى انتهاء الطابور الحالي.'
                  : 'Suspend repeat and autoplay until the current queue finishes.'),
              selected: endOfQueue,
              enabled: canArm || endOfQueue,
              trailing: endOfQueue ? Icon(Icons.check_rounded, color: accent) : null,
              onTap: () {
                player.setSleepAfterQueue(!endOfQueue);
                Navigator.pop(context);
              },
            ),
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(CupertinoIcons.music_note),
                title: Text(s.endOfTrack),
                selected: endOfTrack,
                trailing: endOfTrack ? Icon(Icons.check_rounded, color: accent) : null,
                onTap: () {
                  player.setSleepAfterCurrentTrack(!endOfTrack);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MinutesDialog extends StatefulWidget {
  const _MinutesDialog({required this.ar});
  final bool ar;

  @override
  State<_MinutesDialog> createState() => _MinutesDialogState();
}

class _MinutesDialogState extends State<_MinutesDialog> {
  String _input = '';
  bool _invalid = false;

  void _submit() {
    final normalized = _input.trim().replaceAllMapped(
      RegExp('[٠-٩۰-۹]'),
      (match) => (match[0]!.codeUnitAt(0) & 15).toString(),
    );
    final minutes = RegExp(r'^[0-9]+$').hasMatch(normalized)
        ? int.tryParse(normalized)
        : null;
    if (minutes == null || minutes < 1 || minutes > 1440) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, minutes);
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.ar;
    return AlertDialog(
      scrollable: true,
      title: Text(ar ? 'مدة المؤقت' : 'Custom duration'),
      content: TextField(
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: ar ? 'الدقائق' : 'Minutes',
          helperText: ar ? 'من ١ إلى ١٤٤٠' : '1–1440',
          errorText: !_invalid ? null : ar
              ? 'أدخل عددًا صحيحًا من ١ إلى ١٤٤٠'
              : 'Enter a whole number from 1 to 1440',
          errorMaxLines: 3,
        ),
        onChanged: (value) {
          _input = value;
          if (_invalid) setState(() => _invalid = false);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(ar ? 'بدء المؤقت' : 'Start timer'),
        ),
      ],
    );
  }
}
