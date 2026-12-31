import 'package:beatboss/core/l10n/app_strings.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/theme/style_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The seven identities that existed before the redesign. Their storage ids are
/// written into v1 backups and per-style profile keys, so they must never be
/// renumbered, renamed or reordered.
const _legacyIds = [
  'beatboss',
  'aurora',
  'mornye',
  'monolith',
  'liquid',
  'nightGlow',
  'outlinePop',
];

void main() {
  group('registry', () {
    test('keeps every legacy storage id in place', () {
      expect(AppUiStyle.values.length, greaterThanOrEqualTo(13));
      expect(
        AppUiStyle.values.take(_legacyIds.length).map((s) => s.storageId),
        _legacyIds,
      );
    });

    test('storage ids are unique', () {
      final ids = AppUiStyle.values.map((s) => s.storageId).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('the six new identities are appended after the legacy ones', () {
      final appended = AppUiStyle.values.skip(_legacyIds.length);
      expect(
        appended.map((s) => s.storageId),
        containsAll([
          'retroAnalog',
          'cyberpunk',
          'amoledBlack',
          'monochrome',
          'softTouch',
          'soft3d',
        ]),
      );
    });

    test('every storage id round-trips through the stored-string decoder', () {
      for (final style in AppUiStyle.values) {
        expect(uiStyleFromString(style.storageId), style);
      }
    });

    test('an unknown stored value still falls back to BeatBoss', () {
      expect(uiStyleFromString('not-a-theme'), AppUiStyle.beatboss);
      expect(uiStyleFromString(null), AppUiStyle.beatboss);
      expect(uiStyleFromString(''), AppUiStyle.beatboss);
    });

    test('every identity has geometry and an accent', () {
      for (final style in AppUiStyle.values) {
        expect(style.defaultCoverRadius, greaterThanOrEqualTo(0),
            reason: '${style.storageId} cover radius');
        expect(style.defaultAccent.a, greaterThan(0),
            reason: '${style.storageId} accent must not be transparent');
      }
    });
  });

  group('readiness gate', () {
    test('a style is selectable only when nothing is missing', () {
      for (final style in AppUiStyle.values) {
        expect(StyleRegistry.isSelectable(style),
            StyleRegistry.missingSurfaces(style).isEmpty);
      }
    });

    test('the picker list never contains an unfinished identity', () {
      for (final style in StyleRegistry.selectable) {
        expect(StyleRegistry.isSelectable(style), isTrue);
      }
      for (final style in StyleRegistry.inProgress.keys) {
        expect(StyleRegistry.selectable, isNot(contains(style)));
      }
    });

    test('auto-cycle skips unfinished identities and wraps around', () {
      final ready = StyleRegistry.selectable;
      expect(ready, isNotEmpty);
      for (final style in AppUiStyle.values) {
        final next = StyleRegistry.nextSelectable(style);
        expect(StyleRegistry.isSelectable(next), isTrue);
        if (style == ready.last) expect(next, ready.first);
      }
    });
  });

  group('gallery copy', () {
    final s = AppStrings.forCode('en');

    test('every identity has a name', () {
      for (final style in AppUiStyle.values) {
        expect(_styleName(s, style).trim(), isNotEmpty,
            reason: '${style.storageId} has no gallery name');
      }
    });

    test('the six new identities explain themselves', () {
      for (final style in AppUiStyle.values.skip(_legacyIds.length)) {
        expect(_styleSubtitle(s, style).trim(), isNotEmpty,
            reason: '${style.storageId} has no subtitle');
      }
    });

    test('a missing translation falls back to English, not to the key', () {
      for (final lang in ['es', 'ja', 'de', 'fr', 'zh', 'ko', 'pl']) {
        final strings = AppStrings.forCode(lang);
        expect(_styleName(strings, AppUiStyle.retroAnalog), 'Retro Analog');
        expect(_styleSubtitle(strings, AppUiStyle.soft3d).trim(), isNotEmpty);
      }
      expect(AppStrings.forCode('en').uiThemePending.trim(), isNotEmpty);
    });
  });

  group('theme building', () {
    test('every identity builds a theme in both appearances', () {
      for (final style in AppUiStyle.values) {
        for (final dark in [true, false]) {
          final theme = dark
              ? AppTheme.buildDarkTheme(uiStyle: style)
              : AppTheme.buildLightTheme(uiStyle: style);
          expect(theme.colorScheme.primary.a, greaterThan(0));
          expect(theme.scaffoldBackgroundColor.a, greaterThan(0));
        }
      }
    });

    test('surfaces differ between identities, so the preview is real', () {
      final dark = {
        for (final style in AppUiStyle.values)
          style: AppTheme.shellBackground(true, style),
      };
      expect(dark.values.toSet().length, greaterThan(6));
      expect(AppTheme.shellBackground(true, AppUiStyle.amoledBlack),
          const Color(0xFF000000));
    });

    test('preview palette resolves for every identity', () {
      for (final style in AppUiStyle.values) {
        for (final dark in [true, false]) {
          final scheme = dark
              ? AppTheme.buildDarkTheme(uiStyle: style).colorScheme
              : AppTheme.buildLightTheme(uiStyle: style).colorScheme;
          final palette =
              AppTheme.previewPalette(style, scheme, highContrast: false);
          expect(palette.surface.a, 1);
          expect(palette.action.a, greaterThan(0));
          final high =
              AppTheme.previewPalette(style, scheme, highContrast: true);
          expect(high.halo, high.surface);
        }
      }
    });
  });
}

// The gallery owns these two helpers; the test reads them through a small
// duplicate so a rename shows up as a failing test rather than a silent gap.
String _styleName(AppStrings s, AppUiStyle style) => switch (style) {
      AppUiStyle.beatboss => s.uiThemeBeatboss,
      AppUiStyle.aurora => s.uiThemeAurora,
      AppUiStyle.mornye => s.uiThemeMornye,
      AppUiStyle.monolith => s.uiThemeMonolith,
      AppUiStyle.liquid => s.uiThemeLiquid,
      AppUiStyle.nightGlow => s.uiThemeNightGlow,
      AppUiStyle.outlinePop => s.uiThemeOutlinePop,
      AppUiStyle.retroAnalog => s.uiThemeRetroAnalog,
      AppUiStyle.cyberpunk => s.uiThemeCyberpunk,
      AppUiStyle.amoledBlack => s.uiThemeAmoledBlack,
      AppUiStyle.monochrome => s.uiThemeMonochrome,
      AppUiStyle.softTouch => s.uiThemeSoftTouch,
      AppUiStyle.soft3d => s.uiThemeSoft3d,
    };

String _styleSubtitle(AppStrings s, AppUiStyle style) => switch (style) {
      AppUiStyle.beatboss => s.uiThemeBeatbossSub,
      AppUiStyle.aurora => s.uiThemeAuroraSub,
      AppUiStyle.mornye => s.uiThemeMornyeSub,
      AppUiStyle.retroAnalog => s.uiThemeRetroAnalogSub,
      AppUiStyle.cyberpunk => s.uiThemeCyberpunkSub,
      AppUiStyle.amoledBlack => s.uiThemeAmoledBlackSub,
      AppUiStyle.monochrome => s.uiThemeMonochromeSub,
      AppUiStyle.softTouch => s.uiThemeSoftTouchSub,
      AppUiStyle.soft3d => s.uiThemeSoft3dSub,
      AppUiStyle.monolith ||
      AppUiStyle.liquid ||
      AppUiStyle.nightGlow ||
      AppUiStyle.outlinePop =>
        '',
    };
