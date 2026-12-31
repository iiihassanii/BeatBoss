import 'package:beatboss/features/settings/widgets/settings_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The kit is the only place the settings look is defined, so these tests pin
/// what a row must show and announce: its label, its current value, a chevron
/// only when it navigates, and a switch row that stays one control.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [child]),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a row shows its label, current value and chevron', (tester) async {
    await pump(
      tester,
      SettingsGroupCard(children: [
        SettingsRow(
          label: 'App language',
          value: 'English',
          icon: Icons.language,
          onTap: () {},
        ),
      ]),
    );
    expect(find.text('App language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('a row without a destination shows no chevron', (tester) async {
    await pump(
      tester,
      SettingsGroupCard(children: const [SettingsRow(label: 'Version', value: '2.0.7')]),
    );
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
  });

  testWidgets('tapping a row runs its action once', (tester) async {
    var taps = 0;
    await pump(
      tester,
      SettingsGroupCard(children: [
        SettingsRow(label: 'Themes', onTap: () => taps++),
      ]),
    );
    await tester.tap(find.text('Themes'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('a switch row flips through one control', (tester) async {
    bool? changed;
    await pump(
      tester,
      SettingsGroupCard(children: [
        SettingsSwitchRow(
          label: 'Dock to tray',
          value: false,
          onChanged: (v) => changed = v,
        ),
      ]),
    );
    expect(find.byType(Switch), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(changed, isTrue);
  });

  testWidgets('a group draws a divider between rows only', (tester) async {
    await pump(
      tester,
      SettingsGroupCard(children: const [
        SettingsRow(label: 'One'),
        SettingsRow(label: 'Two'),
        SettingsRow(label: 'Three'),
      ]),
    );
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets('the section header is upper-cased for reading, not shouting',
      (tester) async {
    await pump(tester, const SettingsSectionHeader('Look'));
    expect(find.text('LOOK'), findsOneWidget);
  });

  testWidgets('an icon tile is decorative for a screen reader', (tester) async {
    await pump(
      tester,
      const SettingsIconTile(Icons.palette, color: Colors.purple),
    );
    final semantics = tester.getSemantics(find.byType(SettingsIconTile));
    expect(semantics.label, isEmpty);
  });
}
