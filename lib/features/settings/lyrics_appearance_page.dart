import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../lyrics/lyrics_screen.dart';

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
  }

  void reset() => setState(() {
        size = LyricsDefaults.size;
        opacity = LyricsDefaults.dim;
        centered = LyricsDefaults.centered(style);
        karaoke = LyricsDefaults.karaoke;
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
    return Scaffold(
      appBar: AppBar(title: Text(s.lyrics)),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: saving,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(
                    style.defaultCoverRadius),
                child: LyricsSample(
                  size: size,
                  opacity: opacity,
                  centered: centered,
                  karaoke: karaoke,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                rtl ? 'اضغط على سطر لتجربته' : 'Tap a line to highlight it',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontFamilyFallback: const ['PlexArabic'],
                ),
              ),
              const SizedBox(height: 24),
              Text('${s.lyricsTextSize} · ${size.round()} pt'),
              Slider(
                key: const Key('lyrics-size'),
                value: size,
                min: LyricsDefaults.minSize,
                max: LyricsDefaults.maxSize,
                divisions: 16,
                semanticFormatterCallback: (v) => '${v.round()} pt',
                onChanged: (v) => setState(() => size = v),
              ),
              Text('${s.inactiveLyricsBrightness} · ${(effectiveDim * 100).round()}%'),
              if (highContrast)
                Text(
                  rtl ? 'التباين العالي مفعّل' : 'High contrast is on',
                  key: const ValueKey('lyrics-high-contrast'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontFamilyFallback: const ['PlexArabic'],
                  ),
                )
              else
                Slider(
                key: const Key('lyrics-opacity'),
                value: effectiveDim,
                min: minimum,
                max: LyricsDefaults.maxDim,
                divisions: ((LyricsDefaults.maxDim - minimum) * 100).round(),
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                onChanged: (v) => setState(() => opacity = v),
              ),
              SwitchListTile.adaptive(
                title: Text(s.centerAlignLyrics),
                value: centered,
                onChanged: (v) => setState(() => centered = v),
              ),
              SwitchListTile.adaptive(
                title: Text(rtl ? 'كاريوكي' : 'Karaoke',
                    style: const TextStyle(fontFamilyFallback: ['PlexArabic'])),
                value: karaoke,
                onChanged: (v) => setState(() => karaoke = v),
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
            TextButton(onPressed: saving ? null : reset, child: Text(s.reset)),
            TextButton(
              onPressed: saving ? null : () => Navigator.of(context).pop(),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: saving ? null : apply,
              child: Text(s.apply),
            ),
          ],
        ),
      ),
    );
  }
}
