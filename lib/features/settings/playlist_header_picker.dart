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
                      rtl ? 'معاينة ${draft.label}' : 'Preview ${draft.label}',
                  child: ExcludeSemantics(
                      child: IgnorePointer(child: widget.preview(draft))),
                ),
              ),
            ),
          ),
          Expanded(child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              SettingsSectionHeader(
                  rtl ? 'الترويسة' : 'Header style'),
              SettingsGroupCard(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final option in CollectionTreatment.values)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: draft == option,
                        onSelected: (_) => setState(() => draft = option),
                      ),
                  ]),
                ),
              ]),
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
