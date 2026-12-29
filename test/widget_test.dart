import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/shared/cover_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accent labels keep contrast on both light and dark panels', () {
    for (final bg in [Colors.white, Colors.black, const Color(0xFFF1F7F2)]) {
      for (final accent in [Colors.white, Colors.black, const Color(0xFF1DB954)]) {
        final fg = AppTheme.labelAccent(accent, bg).computeLuminance();
        final surface = bg.computeLuminance();
        final ratio = fg > surface
            ? (fg + .05) / (surface + .05)
            : (surface + .05) / (fg + .05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
    }
  });

  for (final style in AppUiStyle.values) {
    testWidgets('theme smoke: ${style.name} resolves light and dark surfaces',
        (tester) async {
      expect(uiStyleFromString(style.name), style);
      for (final dark in [false, true]) {
        final theme = dark
            ? AppTheme.buildDarkTheme(uiStyle: style)
            : AppTheme.buildLightTheme(uiStyle: style);
        expect(theme.popupMenuTheme.color, isNotNull);
        expect(theme.popupMenuTheme.shape, isNotNull);
        expect(theme.dialogTheme.shape, isNotNull);
        expect(theme.bottomSheetTheme.modalBackgroundColor, isNotNull);
        final scheme = theme.colorScheme;
        final primary = scheme.primary.computeLuminance();
        final ink = scheme.onPrimary.computeLuminance();
        final ratio = primary > ink
            ? (primary + .05) / (ink + .05)
            : (ink + .05) / (primary + .05);
        expect(ratio, greaterThanOrEqualTo(4.5));
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          themeAnimationDuration: Duration.zero,
          home: Scaffold(
            backgroundColor: AppTheme.shellBackground(dark, style),
            body: SingleChildScrollView(
              child: Column(children: [
                Card(child: Text(style.name)),
                for (final value in [4.0, 12.0, 20.0])
                  SizedBox.square(
                    dimension: 60,
                    child: CoverFrame(
                      style: style,
                      preference: value,
                      child: const ColoredBox(color: Colors.blue),
                    ),
                  ),
              ]),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.text(style.name), findsOneWidget);
        expect(find.byType(CoverFrame), findsNWidgets(3));
        expect(CoverFrame.radius(style, 4), 4);
        expect(CoverFrame.radius(style, 20), 20);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
