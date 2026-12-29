import 'package:beatboss/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final style in AppUiStyle.values) {
    testWidgets('theme smoke: ${style.name} resolves light and dark surfaces',
        (tester) async {
      expect(uiStyleFromString(style.name), style);
      for (final dark in [false, true]) {
        final theme = dark
            ? AppTheme.buildDarkTheme(uiStyle: style)
            : AppTheme.buildLightTheme(uiStyle: style);
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          themeAnimationDuration: Duration.zero,
          home: Scaffold(
            backgroundColor: AppTheme.shellBackground(dark, style),
            body: Card(child: Text(style.name)),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.text(style.name), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
