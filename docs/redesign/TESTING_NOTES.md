# Testing notes for the redesign work

## Widget tests must not build a real SettingsService

`SettingsService.init()` starts audio and HRIR work that leaves timers a widget
test never drains. The run then hangs until the harness gives up with
"Bad state: Cannot close sink while adding stream", which reads like a bug in
the widget under test.

Use a fake for anything that only reads settings:

```dart
class _Settings extends Fake with ChangeNotifier implements SettingsService {
  @override
  PlayerDesign get playerDesign => PlayerDesign.current;
  @override
  bool get playerDesignChosen => true;
  @override
  bool get useDynamicPlayerColors => false;
  // ...only the getters the widget reads
}
```

`test/features/design_player_widget_test.dart` and
`test/features/home_ordered_sections_test.dart` follow this. Plain (non-widget)
tests can use the real service with Hive in a temp directory, as
`test/features/player_design_choice_test.dart` does.

## Pump, do not settle, for the Now Playing sheet

The expanded player lives in a modal sheet with its own animations.
`pumpAndSettle` can wait forever there. Pump twice with a fixed duration
instead:

```dart
showDesignExpandedPlayer(context);
await tester.pump();
await tester.pump(const Duration(milliseconds: 500));
```
