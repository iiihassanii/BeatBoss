import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/models/player_controls.dart';
import 'package:beatboss/core/models/player_design.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/features/player/styles/design_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// P07-01/P07-04: one live playback model behind every layout, so opening the
/// player on another design keeps the song and its position.
class _Settings extends Fake with ChangeNotifier implements SettingsService {
  PlayerDesign design = PlayerDesign.current;

  @override
  PlayerDesign get playerDesign => design;
  @override
  bool get playerDesignChosen => true;
  @override
  AppUiStyle get uiStyle => AppUiStyle.soft3d;
  @override
  bool get isDarkMode => true;
  @override
  String get seekbarStyle => 'normal';
  @override
  TransportOrder get transportOrder => TransportOrder.standard;
  @override
  bool get useDynamicPlayerColors => false;
}

class _Library extends Fake with ChangeNotifier implements LocalLibraryService {
  @override
  bool isFavourite(String trackId) => false;
}

class _Player extends Fake with ChangeNotifier implements AudioPlayerService {
  _Player(this.track);

  final Track track;
  final List<int> seeks = [];

  @override
  Track? get currentTrack => track;
  @override
  bool get isPlaying => true;
  @override
  bool get isBuffering => false;
  @override
  Duration get position => const Duration(minutes: 1, seconds: 7);
  @override
  Duration get duration => const Duration(minutes: 3);
  @override
  bool get shuffleEnabled => false;
  @override
  Future<void> seekToSlider(int value) async => seeks.add(value);
  @override
  Future<void> togglePlayPause() async {}
  @override
  Future<void> nextTrack() async {}
  @override
  Future<void> previousTrack() async {}
  @override
  Future<void> toggleShuffle() async {}
}

void main() {
  late _Settings settings;
  late _Player player;
  final track = Track(
    id: 'p07',
    title: 'Night Signals',
    artist: 'Studio Demo',
  );

  setUp(() {
    settings = _Settings();
    player = _Player(track);
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settings),
        ChangeNotifierProvider<AudioPlayerService>.value(value: player),
        ChangeNotifierProvider<LocalLibraryService>.value(value: _Library()),
      ],
      child: MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDesignExpandedPlayer(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('shows the song and its position', (tester) async {
    await open(tester);

    expect(find.text('Night Signals'), findsWidgets);
    expect(find.text('1:07'), findsOneWidget);
    expect(find.text('3:00'), findsOneWidget);
  });

  testWidgets('the chosen layout is the one that opens', (tester) async {
    settings.design = PlayerDesign.vinyl;
    await open(tester);

    expect(find.byKey(const ValueKey('design-player-body-vinyl')),
        findsOneWidget);
    expect(find.text('1:07'), findsOneWidget);
  });
}
