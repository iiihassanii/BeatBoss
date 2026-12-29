import 'dart:io';
import 'dart:ui' as ui;

import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/app_shell.dart' show SlideIndexedStack;
import 'package:beatboss/features/shared/beatboss_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const mint = Color(0xff91f9d6);
const themeBg = Color(0xff0c141f);
const frame = Color(0xff24343d);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final boundary = GlobalKey();
  setUpAll(() async {
    final fonts = Platform.environment['BEATBOSS_TEST_FONTS'];
    if (fonts == null) return;
    for (final (family, file) in [
      ('Google Sans Flex', 'GoogleSansFlex.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf')
    ]) {
      final data = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(data))))
          .load();
    }
  });
  Future<void> pump(WidgetTester t, Widget child,
      {bool reduced = false}) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
              scaffoldBackgroundColor: themeBg,
              colorScheme: const ColorScheme.dark(primary: mint),
              textTheme: ThemeData.dark()
                  .textTheme
                  .apply(fontFamily: 'Google Sans Flex')),
          home: Builder(
              builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(disableAnimations: reduced),
                  child: Scaffold(body: child))),
        )));
  }

  Future<void> capture(WidgetTester t, String name, Rect crop) async {
    final dest = Platform.environment['BEATBOSS_TEST_PREVIEWS'];
    if (dest == null) return;
    await t.runAsync(() async {
      final img = await (boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage(pixelRatio: 1);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(img, crop,
          Rect.fromLTWH(0, 0, crop.width * 2, crop.height * 2), Paint());
      final p = recorder.endRecording();
      final section =
          await p.toImage((crop.width * 2).round(), (crop.height * 2).round());
      final data = (await section.toByteData(format: ui.ImageByteFormat.png))!;
      await File('$dest/$name.png').writeAsBytes(data.buffer.asUint8List());
      p.dispose();
      img.dispose();
      section.dispose();
    });
  }

  testWidgets(
      'transport feedback compresses visuals without moving the tap target',
      (t) async {
    var taps = 0;
    final button = FilledButton(
        key: const ValueKey('motion-button'),
        onPressed: () => taps++,
        child: const Icon(Icons.pause_rounded));
    await pump(t, Center(child: MotionPress(child: button)));
    final loc = t.getTopLeft(find.byKey(const ValueKey('motion-button'))) +
        const Offset(9, 12);
    final gesture = await t.startGesture(loc);
    await t.pump();
    await t.pump(BeatBossMotion.press);
    final tx = find
        .descendant(
            of: find.byType(MotionPress), matching: find.byType(Transform))
        .first;
    expect(t.widget<Transform>(tx).transform.entry(0, 0), closeTo(.945, .002));
    expect(t.widget<Transform>(tx).transformHitTests, isFalse);
    await gesture.up();
    await t.pump();
    await t.pump(BeatBossMotion.release);
    expect(taps, 1);
    expect(t.widget<Transform>(tx).transform.entry(0, 0), 1);
    await pump(t, Center(child: MotionPress(child: button)), reduced: true);
    final press = await t
        .startGesture(t.getCenter(find.byKey(const ValueKey('motion-button'))));
    await t.pump();
    expect(t.widget<Transform>(tx).transform.entry(0, 0), 1);
    await press.cancel();
  });
  testWidgets(
      'tab move uses 180 ms, 10 px, preserves subtree, and disappears under Reduce Motion',
      (t) async {
    final index = ValueNotifier(0);
    addTearDown(index.dispose);
    final pages = Center(
        child: ValueListenableBuilder<int>(
            valueListenable: index,
            builder: (context, n, _) => SlideIndexedStack(
                index: n, children: const [Text('Home'), Text('Library')])));
    await pump(t, pages);
    index.value = 1;
    await t.pump();
    final tx = find
        .descendant(
            of: find.byType(SlideIndexedStack),
            matching: find.byType(Transform))
        .first;
    expect(t.widget<Transform>(tx).transform.entry(0, 3), closeTo(10, .01));
    await t.pump(BeatBossMotion.tab);
    expect(t.widget<Transform>(tx).transform.entry(0, 3), 0);
    await pump(t, pages, reduced: true);
    index.value = 0;
    await t.pump();
    expect(t.widget<Transform>(tx).transform.entry(0, 3), 0);
    expect(find.text('Home'), findsOneWidget);
  });
  testWidgets('first-open rows stagger once, not after insert or order change',
      (t) async {
    final entries = ValueNotifier<List<String>>([
      'Night Signals',
      'Soft Horizon',
      'Midnight Echo',
      'Glass Waves',
      'Moving Still',
      'Cold Moon'
    ]);
    addTearDown(entries.dispose);
    final list = ValueListenableBuilder<List<String>>(
        valueListenable: entries,
        builder: (context, ids, _) => FirstOpenListMotion(
            ids: ids,
            builder: (context, reveal) => ListView(children: [
                  const SizedBox(height: 36),
                  const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text('Library',
                          style: TextStyle(
                              fontSize: 28, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 16),
                  for (final row in ids)
                    reveal(
                        row,
                        ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            leading:
                                const Icon(Icons.album_outlined, color: mint),
                            title: Text(row),
                            subtitle: const Text('Studio Demo')))
                ])));
    await pump(t, list);
    await t.pump();
    await t.pump(const Duration(milliseconds: 76));
    double fade(String id) => t
        .widget<Opacity>(find
            .descendant(
                of: find.byKey(ValueKey<Object>(id)),
                matching: find.byType(Opacity))
            .first)
        .opacity;
    expect(fade('Night Signals'), greaterThan(fade('Midnight Echo')));
    expect(find.byKey(const ValueKey<Object>('Cold Moon')), findsNothing);
    await capture(
        t, 'BeatBoss-Motion-Real-List', const Rect.fromLTWH(0, 0, 390, 420));
    await t.pump(const Duration(milliseconds: 400));
    entries.value = ['New entry', ...entries.value.reversed];
    await t.pump();
    expect(fade('Night Signals'), 1);
    expect(find.byKey(const ValueKey<Object>('New entry')), findsNothing);
  });
  testWidgets('theme motion obeys system reduction for every style', (t) async {
    for (final reduced in [false, true]) {
      for (final style in AppUiStyle.values) {
        await pump(
          t,
          MotionScope(
            style: style,
            child: Builder(builder: (context) {
              final duration = BeatBossMotion.queueStyle(context).duration;
              expect(
                duration,
                reduced
                    ? Duration.zero
                    : BeatBossMotion.queueEnter * MotionScope.tempo(style),
              );
              return const SizedBox.shrink();
            }),
          ),
          reduced: reduced,
        );
      }
    }
  });

  testWidgets(
      'queue uses the native draggable route with specified durations and reduced motion',
      (t) async {
    Future<void> run(bool reduced) async {
      await pump(
          t,
          Center(
              child: Builder(
                  builder: (context) => FilledButton(
                      onPressed: () {
                        showModalBottomSheet<void>(
                            context: context,
                            sheetAnimationStyle:
                                BeatBossMotion.queueStyle(context),
                            enableDrag: true,
                            builder: (_) => const SizedBox(
                                height: 380,
                                child: Center(child: Text('Queue'))));
                      },
                      child: const Text('Open queue')))),
          reduced: reduced);
      await t.tap(find.text('Open queue'));
      await t.pump();
      final route =
          ModalRoute.of(t.element(find.text('Queue')))! as TransitionRoute;
      expect(route.transitionDuration,
          reduced ? Duration.zero : BeatBossMotion.queueEnter);
      expect(route.reverseTransitionDuration,
          reduced ? Duration.zero : BeatBossMotion.queueExit);
      await t.pumpAndSettle();
      await t.fling(find.text('Queue'), const Offset(0, 340), 1100);
      await t.pumpAndSettle();
      expect(find.text('Queue'), findsNothing);
    }

    await run(false);
    await run(true);
  });
  testWidgets(
      'real progress stays read-only and the terminal state settles without moving nearby content',
      (t) async {
    final state = ValueNotifier(false);
    addTearDown(state.dispose);
    await pump(
        t,
        Center(
            child: SizedBox(
                width: 350,
                child: Card(
                    color: frame,
                    child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Night Signals',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 23)),
                              const Text('Studio Demo'),
                              const SizedBox(height: 18),
                              ValueListenableBuilder<bool>(
                                  valueListenable: state,
                                  builder: (context, done, _) =>
                                      DownloadCompletionMotion(
                                          progress: .42,
                                          finished: done,
                                          failed: false,
                                          label: done
                                              ? 'Available offline'
                                              : 'Downloading')),
                              const SizedBox(height: 8),
                              const Text('Downloads', key: ValueKey('fixed'))
                            ]))))));
    final before = t.getRect(find.byKey(const ValueKey('fixed')));
    expect(
        t
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        .42);
    await capture(t, 'BeatBoss-Motion-Real-Download-Running',
        const Rect.fromLTWH(0, 310, 390, 220));
    state.value = true;
    await t.pump();
    await t.pump(const Duration(milliseconds: 95));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(t.getRect(find.byKey(const ValueKey('fixed'))), before);
    await t.pump(BeatBossMotion.completion);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Available offline'), findsOneWidget);
    await capture(t, 'BeatBoss-Motion-Real-Download-Done',
        const Rect.fromLTWH(0, 310, 390, 220));
  });
}
