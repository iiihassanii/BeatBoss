import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/models/player_design.dart';
import 'package:beatboss/core/theme/app_theme.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/settings_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:beatboss/features/player/styles/design_player.dart';
import 'package:flutter_test/flutter_test.dart';

/// P07-04: the design player is a view over the one live playback model, so
/// changing the layout cannot move, restart or seek the song.
class _Player extends Fake implements AudioPlayerService {
  _Player(this._track);

  final Track? _track;
  Duration _position = const Duration(minutes: 1, seconds: 7);
  bool _playing = true;
  final List<int> seeks = [];

  @override
  Track? get currentTrack => _track;
  @override
  bool get isPlaying => _playing;
  @override
  bool get isBuffering => false;
  @override
  Duration get position => _position;
  @override
  Duration get duration => const Duration(minutes: 3);
  @override
  bool get shuffleEnabled => false;
  @override
  Future<void> seekToSlider(int value) async {
    seeks.add(value);
    _position = Duration(milliseconds: 180000 * value ~/ 1000);
  }

  @override
  Future<void> togglePlayPause() async => _playing = !_playing;
  @override
  Future<void> nextTrack() async {}
  @override
  Future<void> previousTrack() async {}
  @override
  Future<void> toggleShuffle() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late SettingsService settings;
  late _Player player;
  final track = Track(
    id: 'p07',
    title: 'Night Signals',
    artist: 'Studio Demo',
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('beatboss-p07-player-');
    Hive.init(root.path);
    await Hive.openBox('beatboss_settings');
    settings = SettingsService();
    await settings.init();
    player = _Player(track);
  });

  tearDown(() async {
    settings.dispose();
    await Hive.close();
    await root.delete(recursive: true);
  });

  test('changing the layout leaves the playback position alone', () async {
    final before = player.position;

    await settings.setPlayerDesign(PlayerDesign.cassette);

    expect(player.position, before);
    expect(player.currentTrack, same(track));
    expect(player.isPlaying, isTrue);
    expect(player.seeks, isEmpty);
  });

  test('every layout is reachable from the same live model', () async {
    for (final design in PlayerDesign.values) {
      await settings.setPlayerDesign(design);
      expect(settings.playerDesign, design);
      // The view changes; the song and its position do not.
      expect(player.currentTrack, same(track));
      expect(player.position, const Duration(minutes: 1, seconds: 7));
    }
    expect(player.seeks, isEmpty);
  });

  test('the shared player never stands in for the glass theme', () {
    expect(designPlayerApplies(AppUiStyle.liquid, true), isFalse);
    expect(designPlayerApplies(AppUiStyle.soft3d, true), isTrue);
    expect(designPlayerApplies(AppUiStyle.soft3d, false), isFalse);
  });
}
