import 'dart:async';

import 'package:beatboss/core/services/addon_service.dart';
import 'package:beatboss/core/services/audio_handler.dart';
import 'package:beatboss/core/services/audio_player_service.dart';
import 'package:beatboss/core/services/discord_rpc_service.dart';
import 'package:beatboss/core/services/history_service.dart';
import 'package:beatboss/core/services/last_fm_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Handler extends Fake implements AppAudioHandler {
  final states = StreamController<PlaybackSnapshot>.broadcast(sync: true);
  final saved = <double>[];
  int pauses = 0;
  Completer<void>? pendingPause;

  @override
  double volume = 0.8;

  @override
  Stream<PlaybackSnapshot> get playbackStream => states.stream;

  @override
  Stream<CurrentTrackEvent> get currentTrackStream => const Stream.empty();

  @override
  Stream<QueueSnapshot> get queueStream => const Stream.empty();

  @override
  Stream<Duration> get positionStream => const Stream.empty();

  @override
  Null get currentStreamResult => null;

  @override
  Future<void> pause() async {
    pauses++;
    await pendingPause?.future;
  }

  @override
  Future<void> setVolume(double value, {bool persist = true}) async {
    volume = value;
    if (persist) saved.add(value);
  }
}

class _LastFm extends Fake implements LastFmService {
  @override
  Future<void> init() async {}
}

class _Discord extends Fake implements DiscordRpcService {
  @override
  void clearPresence() {}

  @override
  void dispose() {}
}

class _Addons extends Fake implements AddonService {}

class _History extends Fake implements HistoryService {}

void main() {
  const tick = Duration(seconds: 1);
  late _Handler handler;
  late AudioPlayerService player;

  void start() {
    handler = _Handler();
    player = AudioPlayerService(
      handler: handler,
      addonService: _Addons(),
      historyService: _History(),
      lastFmService: _LastFm(),
      discordRpcService: _Discord(),
    );
    addTearDown(() async {
      player.dispose();
      await handler.states.close();
    });
    player.startSleepTimer(const Duration(seconds: 3));
  }

  testWidgets('T12 playback changes do not cancel the countdown', (tester) async {
    start();
    handler.states.add(const PlaybackSnapshot(playing: true));
    await tester.pump(tick);
    expect(player.sleepTimerRemaining, const Duration(seconds: 2));
    handler.states.add(const PlaybackSnapshot());
    handler.states.add(const PlaybackSnapshot(playing: true));
    await tester.pump(const Duration(seconds: 5));
    expect(handler.pauses, 1);
    expect(player.isSleepTimerActive, isFalse);
    expect(handler.volume, 0.8);
    expect(handler.saved, isEmpty);
  });

  testWidgets('T12 cancel restores the latest user volume', (tester) async {
    start();
    await tester.pump(tick);
    expect(handler.volume, closeTo(0.16, 0.001));
    await player.setVolume(0.5);
    await tester.pump(tick);
    expect(handler.volume, closeTo(0.05, 0.001));
    player.cancelSleepTimer();
    await tester.pump(const Duration(seconds: 4));
    expect(handler.volume, 0.5);
    expect(handler.saved, [0.5]);
    expect(handler.pauses, 0);
  });

  testWidgets('T12 late pause cannot overwrite a new user volume', (tester) async {
    start();
    handler.pendingPause = Completer<void>();
    await tester.pump(const Duration(seconds: 3));
    expect(handler.pauses, 1);
    await player.setVolume(0.4);
    handler.pendingPause!.complete();
    await tester.pump();
    expect(handler.volume, 0.4);
    expect(handler.saved, [0.4]);
  });

  testWidgets('T12 delayed pause leaves a replacement fade intact', (tester) async {
    start();
    handler.pendingPause = Completer<void>();
    await tester.pump(const Duration(seconds: 3));
    player.startSleepTimer(const Duration(seconds: 5));
    await tester.pump(tick);
    expect(handler.volume, closeTo(0.32, 0.001));
    handler.pendingPause!.complete();
    await tester.pump();
    expect(handler.volume, closeTo(0.32, 0.001));
    player.cancelSleepTimer();
    expect(handler.volume, 0.8);
    expect(handler.saved, isEmpty);
  });

  testWidgets('T12 switching to end of track stops the countdown', (tester) async {
    start();
    await tester.pump(tick);
    player.setSleepAfterCurrentTrack(true);
    await tester.pump(const Duration(seconds: 5));
    expect(handler.pauses, 0);
    expect(player.sleepAfterCurrentTrack, isTrue);
    expect(handler.volume, 0.8);
    expect(handler.saved, isEmpty);
    player.cancelSleepTimer();
    expect(player.isSleepTimerActive, isFalse);
  });
}
