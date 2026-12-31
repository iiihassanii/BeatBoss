import 'package:beatboss/core/models/home_layout.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/features/home/widgets/home_order.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// The style Home views hand their blocks to [HomeOrderedSections], so this is
/// what decides the sequence on screen once the user reorders or hides a block.
class _Settings extends Fake with ChangeNotifier implements SettingsService {
  _Settings(this.homeLayout, this.homeSections);

  @override
  final HomeLayout homeLayout;
  @override
  final String homeSections;
}

void main() {
  Widget harness(SettingsService settings, Widget child) =>
      ChangeNotifierProvider<SettingsService>.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      );

  Map<HomeBlock, Widget> blocks() => {
        for (final block in [
          HomeBlock.picks,
          HomeBlock.playlists,
          HomeBlock.charts,
          HomeBlock.tags,
        ])
          block: SizedBox(height: 40, child: Text(block.id)),
      };

  testWidgets('renders the blocks in the saved order', (tester) async {
    final settings = _Settings(HomeLayout.theme, 'charts,tags,picks,playlists');
    await tester.pumpWidget(harness(settings, HomeOrderedSections(sections: blocks())));
    await tester.pump();

    final charts = tester.getTopLeft(find.text('charts')).dy;
    final tags = tester.getTopLeft(find.text('tags')).dy;
    final picks = tester.getTopLeft(find.text('picks')).dy;
    final playlists = tester.getTopLeft(find.text('playlists')).dy;

    expect(charts < tags && tags < picks && picks < playlists, isTrue,
        reason: 'the saved order must win over the composition order');
  });

  testWidgets('leaves a hidden block out', (tester) async {
    final settings = _Settings(HomeLayout.theme, 'charts,-picks,tags,playlists');
    await tester.pumpWidget(harness(settings, HomeOrderedSections(sections: blocks())));
    await tester.pump();

    expect(find.text('charts'), findsOneWidget);
    expect(find.text('picks'), findsNothing);
  });

  testWidgets('a block this screen does not build takes no space',
      (tester) async {
    final settings = _Settings(HomeLayout.theme, '');
    final partial = blocks()..remove(HomeBlock.tags);
    await tester.pumpWidget(harness(settings, HomeOrderedSections(sections: partial)));
    await tester.pump();

    expect(find.text('tags'), findsNothing);
    expect(find.text('picks'), findsOneWidget);
  });
}
