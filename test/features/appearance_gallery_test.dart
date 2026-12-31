import 'dart:io';

import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/settings/appearance_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

/// The picker is the only place a user chooses an identity, so these tests hold
/// the three promises it makes: every identity is offered, a tap previews
/// without applying, and the appearance toggle never changes the saved mode.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late SettingsService settings;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('beatboss-gallery-');
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        switch (call.method) {
          case 'getTemporaryDirectory':
          case 'getApplicationSupportDirectory':
            return dir.path;
          default:
            throw MissingPluginException(call.method);
        }
      },
    );
    Hive.init(dir.path);
    final box = await Hive.openBox('beatboss_settings');
    await box.put('hrir_path', '/unused-test.wav');
    settings = SettingsService();
    await settings.init();
    await settings.setUiStyle(AppUiStyle.beatboss);
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), null);
    await dir.delete(recursive: true);
  });

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: settings,
        child: const MaterialApp(home: AppearanceGallery()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('offers every identity in the enum', (tester) async {
    await open(tester);
    // The list is lazy, so count the slots it will build and then walk to the
    // last identity to prove it is reachable, not just declared.
    final list = tester.widget<ListView>(find.byType(ListView));
    final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.childCount, AppUiStyle.values.length * 2 - 1);
    final last = AppUiStyle.values.last;
    final tile = find.byKey(ValueKey('preview-${last.name}'));
    await tester.scrollUntilVisible(tile, 300,
        scrollable: find.byType(Scrollable).first);
    expect(tile, findsOneWidget);
  });

  testWidgets('a tap previews without applying', (tester) async {
    await open(tester);
    final target = AppUiStyle.cyberpunk;
    final tile = find.byKey(ValueKey('preview-${target.name}'));
    await tester.scrollUntilVisible(tile, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.uiStyle, AppUiStyle.beatboss,
        reason: 'previewing must not change the saved theme');
    expect(find.byKey(const ValueKey('preview-status')), findsOneWidget);
  });

  testWidgets('the appearance toggle changes the preview, not the setting',
      (tester) async {
    final before = settings.isDarkMode;
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('preview-appearance-light')));
    await tester.pumpAndSettle();
    expect(settings.isDarkMode, before);
    await tester.tap(find.byKey(const ValueKey('preview-appearance-dark')));
    await tester.pumpAndSettle();
    expect(settings.isDarkMode, before);
  });

  testWidgets('Apply stays disabled until the preview differs', (tester) async {
    await open(tester);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    final tile = find.byKey(const ValueKey('preview-monochrome'));
    await tester.scrollUntilVisible(tile, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });
}
