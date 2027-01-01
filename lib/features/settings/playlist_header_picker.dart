import 'package:flutter/material.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/settings_kit.dart';
import '../shared/collection_hero.dart';

typedef HeaderPreview = Widget Function(CollectionTreatment choice);

class PlaylistHeaderPicker extends StatefulWidget {
  const PlaylistHeaderPicker({
    super.key,
    required this.current,
    required this.preview,
  });

  final CollectionTreatment? current;
  final HeaderPreview preview;

  static Future<void> edit(BuildContext context, SettingsService settings,
      HeaderPreview preview) async {
    final style = settings.uiStyle;
    final initial = settings.playlistHeader;
    final direction = Directionality.of(context);
    var changed = false;
    void guard() {
      if (settings.uiStyle != style || settings.playlistHeader != initial) {
        changed = true;
      }
    }

    settings.addListener(guard);
    try {
      final result = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => Directionality(
          textDirection: direction,
          child: PlaylistHeaderPicker(current: initial, preview: preview),
        ),
      );
      if (result == null || changed || !context.mounted) return;
      await settings.setPlaylistHeader(CollectionTreatment.read(result));
    } finally {
      settings.removeListener(guard);
    }
  }

  @override
  State<PlaylistHeaderPicker> createState() => _PlaylistHeaderPickerState();
}

class _PlaylistHeaderPickerState extends State<PlaylistHeaderPicker> {
  late CollectionTreatment draft = widget.current ?? CollectionTreatment.amoled;

  String _label(CollectionTreatment choice, bool rtl) {
    if (!rtl) return choice.label;
    return switch (choice) {
      CollectionTreatment.amoled => 'أسود AMOLED',
      CollectionTreatment.monochrome => 'أحادي اللون',
      CollectionTreatment.retroAnalog => 'كلاسيكي',
      CollectionTreatment.softTouch => 'ناعم',
      CollectionTreatment.cyberpunk => 'سايبربانك',
      CollectionTreatment.soft3d => 'ثلاثي الأبعاد',
    };
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final arabic = rtl ? const TextStyle(fontFamily: 'PlexArabic') : null;
    final colors = Theme.of(context).colorScheme;
    final action = AppTheme.labelAccent(colors.primary, colors.surface);
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: .92,
        child: Column(children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 4),
            child: Row(children: [
              Expanded(child: Text(rtl ? 'ترويسة قائمة التشغيل' : 'Playlist header',
                  style: Theme.of(context).textTheme.titleLarge?.merge(arabic))),
              const CloseButton(),
            ]),
          ),
          // The header sample stays pinned while the choices scroll, so a pick
          // shows its result at the moment it is made.
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                child: Semantics(
                  liveRegion: true,
                  label:
                      rtl ? 'معاينة ${_label(draft, true)}' : 'Preview ${draft.label}',
                  child: ExcludeSemantics(
                      child: ExcludeFocus(
                        child: IgnorePointer(child: widget.preview(draft)),
                      )),
                ),
              ),
            ),
          ),
          Expanded(child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              SettingsSectionHeader(
                  rtl ? 'الترويسة' : 'Header style'),
              LayoutBuilder(builder: (context, bounds) {
                final columns = (bounds.maxWidth / 142).floor().clamp(1, 3).toInt();
                final width = (bounds.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (final option in CollectionTreatment.values)
                    SizedBox(
                      width: width,
                      child: Semantics(
                        button: true,
                        selected: draft == option,
                        label: _label(option, rtl),
                        onTap: () => setState(() => draft = option),
                        excludeSemantics: true,
                        child: Material(
                          color: colors.surfaceContainerLow,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: draft == option ? action : colors.outlineVariant,
                              width: draft == option ? 2 : 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () => setState(() => draft = option),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(children: [
                                SizedBox(
                                  height: 138,
                                  width: double.infinity,
                                  child: ExcludeFocus(
                                    child: IgnorePointer(
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: SizedBox(
                                          width: 360,
                                          child: widget.preview(option),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(children: [
                                  Icon(draft == option
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                      size: 20, color: draft == option
                                          ? action : colors.onSurfaceVariant),
                                  const SizedBox(width: 6),
                                  Expanded(child: Text(_label(option, rtl),
                                      style: Theme.of(context).textTheme.labelLarge?.merge(arabic))),
                                ]),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]);
              }),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                child: Text(
                    rtl
                        ? 'يُحفظ لهذا الثيم فقط'
                        : 'Applies to this theme only',
                    style: arabic),
              ),
            ],
          )),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(spacing: 12, alignment: WrapAlignment.center, children: [
              if (widget.current != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, 'default'),
                  style: TextButton.styleFrom(
                    foregroundColor: action,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(rtl ? 'استعادة الافتراضي' : 'Restore default', style: arabic),
                ),
              FilledButton(
                onPressed: draft == widget.current ? null : () => Navigator.pop(context, draft.id),
                style: FilledButton.styleFrom(
                  backgroundColor: action,
                  foregroundColor: AppTheme.labelAccent(colors.surface, action),
                  minimumSize: const Size(92, 48),
                ),
                child: Text(rtl ? 'تطبيق' : 'Apply', style: arabic),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
