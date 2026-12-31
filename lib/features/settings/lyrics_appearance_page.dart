import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/lyrics_text_style.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../lyrics/lyrics_screen.dart';
import 'widgets/settings_kit.dart';

class LyricsAppearancePage extends StatefulWidget {
  const LyricsAppearancePage({super.key});

  @override
  State<LyricsAppearancePage> createState() => _LyricsAppearancePageState();
}

class _LyricsAppearancePageState extends State<LyricsAppearancePage> {
  late final AppUiStyle style;
  late double size;
  late double opacity;
  late bool centered;
  late bool karaoke;
  late LyricsTextStyle textStyle;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsService>();
    style = settings.uiStyle;
    size = settings.lyricsFontSize;
    opacity = settings.lyricsDimOpacity;
    centered = style.hasReferenceLyrics
        ? settings.referenceLyricsCentered
        : settings.lyricsCentered;
    karaoke = settings.karaokeLyrics;
    textStyle = settings.lyricsTextStyle;
  }

  void reset() => setState(() {
        size = LyricsDefaults.size;
        opacity = LyricsDefaults.dim;
        centered = LyricsDefaults.centered(style);
        karaoke = LyricsDefaults.karaoke;
        textStyle = LyricsTextStyle.forStorageId(style.storageId);
      });

  Future<void> apply() async {
    setState(() => saving = true);
    try {
      await context.read<SettingsService>().applyLyricsAppearance(
            style: style,
            size: size,
            opacity: opacity,
            centered: centered,
            karaoke: karaoke,
            textStyle: textStyle,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      final rtl = Directionality.of(context) == TextDirection.rtl;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(rtl
            ? 'تعذر الحفظ. افتح المعاينة مرة أخرى.'
            : 'Could not save. Reopen the preview and try again.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final minimum = LyricsDefaults.minimumDim(
      reference: style.hasReferenceLyrics,
      karaoke: karaoke,
    );
    final effectiveDim = highContrast
        ? LyricsDefaults.highContrastDim
        : opacity.clamp(minimum, LyricsDefaults.maxDim).toDouble();
    final accent = AppTheme.labelAccent(
        theme.colorScheme.primary, theme.scaffoldBackgroundColor);
    final ink = AppTheme.labelAccent(theme.colorScheme.onPrimary, accent);
    const arabic = TextStyle(fontFamilyFallback: ['PlexArabic']);
    final action = TextButton.styleFrom(
      foregroundColor: accent,
      minimumSize: const Size(48, 48),
    );
    return Scaffold(
      appBar: AppBar(title: Text(rtl ? 'الكلمات' : s.lyrics, style: arabic)),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: saving,
          child: Column(
            children: [
              // The sample stays pinned while the controls scroll under it, so
              // a change is visible at the moment it is made.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                      style.defaultCoverRadius),
                  child: LyricsSample(
                    size: size,
                    opacity: opacity,
                    centered: centered,
                    karaoke: karaoke,
                    textStyle: textStyle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  rtl ? 'اضغط على سطر لتجربته' : 'Tap a line to highlight it',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontFamilyFallback: const ['PlexArabic'],
                  ),
                ),
              ),
              Expanded(
                // A handful of rows, so they all build: a lazy list dropped
                // the brightness row off a small screen, and a value a user
                // cannot scroll to is not shown at all.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    SettingsSectionHeader(rtl ? 'الكلمات' : s.lyrics),
                    SettingsGroupCard(children: [
                      SettingsRow(
                        key: const ValueKey('lyrics-text-style'),
                        label: rtl ? 'شكل النص' : 'Text style',
                        value: rtl ? textStyle.arabic : textStyle.label,
                        icon: Icons.text_fields_rounded,
                        onTap: () async {
                          final picked = await showDialog<LyricsTextStyle>(
                            context: context,
                            builder: (_) => _LyricsStylePicker(
                              selected: textStyle,
                              size: size,
                              centered: centered,
                            ),
                          );
                          if (picked != null && mounted) {
                            setState(() => textStyle = picked);
                          }
                        },
                      ),
                      SettingsSliderRow(
                        label: rtl ? 'حجم الخط' : s.lyricsTextSize,
                        reading: '${size.round()} pt',
                        icon: Icons.format_size_rounded,
                        child: Slider(
                          key: const Key('lyrics-size'),
                          value: size,
                          min: LyricsDefaults.minSize,
                          max: LyricsDefaults.maxSize,
                          divisions: 16,
                          semanticFormatterCallback: (v) => '${v.round()} pt',
                          onChanged: (v) => setState(() => size = v),
                        ),
                      ),
                      if (highContrast)
                        SettingsRow(
                          key: const ValueKey('lyrics-high-contrast'),
                          label: rtl ? 'التباين العالي' : 'High contrast',
                          // The saved value is ignored while high contrast is
                          // on, so show the brightness that is actually used.
                          value: '${rtl ? 'مفعّل' : 'On'} · ${(effectiveDim * 100).round()}%',
                          icon: Icons.contrast_rounded,
                        )
                      else
                        SettingsSliderRow(
                          label: rtl ? 'سطوع السطور الأخرى' : s.inactiveLyricsBrightness,
                          reading: '${(effectiveDim * 100).round()}%',
                          icon: Icons.brightness_6_rounded,
                          child: Slider(
                            key: const Key('lyrics-opacity'),
                            value: effectiveDim,
                            min: minimum,
                            max: LyricsDefaults.maxDim,
                            divisions:
                                ((LyricsDefaults.maxDim - minimum) * 100)
                                    .round(),
                            semanticFormatterCallback: (v) =>
                                '${(v * 100).round()}%',
                            onChanged: (v) => setState(() => opacity = v),
                          ),
                        ),
                      SettingsSwitchRow(
                        label: rtl ? 'توسيط الكلمات' : s.centerAlignLyrics,
                        value: centered,
                        icon: Icons.format_align_center_rounded,
                        onChanged: (v) => setState(() => centered = v),
                      ),
                      SettingsSwitchRow(
                        label: rtl ? 'كاريوكي' : 'Karaoke',
                        value: karaoke,
                        icon: Icons.mic_rounded,
                        subtitle: textStyle.animates
                            ? null
                            : (rtl
                                ? 'شكل النص المختار لا يحرّك الكلمات'
                                : 'The chosen text style does not animate words'),
                        onChanged: (v) => setState(() => karaoke = v),
                      ),
                    ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              style: action,
              onPressed: saving ? null : reset,
              child: Text(rtl ? 'إعادة ضبط' : s.reset, style: arabic),
            ),
            TextButton(
              style: action,
              onPressed: saving ? null : () => Navigator.of(context).pop(),
              child: Text(rtl ? 'إلغاء' : s.cancel, style: arabic),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: ink,
                minimumSize: const Size(72, 48),
              ),
              onPressed: saving ? null : apply,
              child: Text(rtl ? 'تطبيق' : s.apply, style: arabic),
            ),
          ],
        ),
      ),
    );
  }
}

/// The six lyric text styles, each shown in its own typeface so the choice is
/// made by looking at type, not at a name. The sample line uses the same
/// families the lyrics screen will use, including the Arabic companion.
class _LyricsStylePicker extends StatelessWidget {
  const _LyricsStylePicker({
    required this.selected,
    required this.size,
    required this.centered,
  });

  final LyricsTextStyle selected;
  final double size;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final scheme = Theme.of(context).colorScheme;
    final sample = rtl ? 'نمشي على ضو القمر' : 'Silver sky';
    return AlertDialog(
      scrollable: true,
      title: Text(rtl ? 'شكل نص الكلمات' : 'Lyric text style'),
      contentPadding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      content: SizedBox(
        width: 360,
        // A column, not a list: the dialog measures its content, and a lazy
        // viewport cannot answer an intrinsic-width query.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final style in LyricsTextStyle.values)
              Semantics(
                selected: style == selected,
                button: true,
                label: rtl ? style.arabic : style.label,
                child: InkWell(
                  key: ValueKey('lyrics-style-${style.id}'),
                  onTap: () => Navigator.pop(context, style),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                rtl ? style.arabic : style.label,
                                style: TextStyle(
                                  fontFamily: style.fontFamily,
                                  fontFamilyFallback: [style.arabicFamily],
                                  fontSize: 13,
                                  letterSpacing: style.letterSpacing,
                                  color: scheme.onSurface.withValues(alpha: .6),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sample,
                                textAlign:
                                    centered ? TextAlign.center : TextAlign.start,
                                style: TextStyle(
                                  fontFamily: style.fontFamily,
                                  fontFamilyFallback: [style.arabicFamily],
                                  fontSize: size + style.sizeOffset,
                                  fontWeight: style.activeWeight,
                                  letterSpacing: style.letterSpacing,
                                  height: style.height,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (style == selected) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.check_circle_rounded,
                              size: 22, color: scheme.primary),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(rtl ? 'إغلاق' : 'Close'),
        ),
      ],
    );
  }
}
