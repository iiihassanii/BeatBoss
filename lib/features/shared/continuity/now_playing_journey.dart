import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/audio_player_service.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../player/widgets/now_playing_cover_reveal.dart';

/// Where the journey into Now Playing began. Recorded for continuity checks;
/// it never changes playback.
enum NowPlayingEntry { miniPlayer, trackCover, queue, lyrics, surface }

/// A theme's expanded player.
///
/// [origin] is the pressed cover when the surface could measure one, so a
/// theme that animates the reveal starts from the real artwork instead of the
/// middle of the screen. A theme without that animation ignores it.
typedef NowPlayingOpener = void Function(
    BuildContext context, NowPlayingCoverOrigin? origin);

/// One door into Now Playing for every style and every surface.
///
/// A style registers its expanded player once; the mini player, a track tile
/// and any later surface then open the same sheet with the same rules: one
/// sheet at a time, the root navigator so it covers pushed routes, and the
/// pressed cover carried through. A style that registers nothing uses the
/// shared player bar's own sheet, so a new identity is never unreachable and
/// never needs a switch in every caller.
abstract final class NowPlayingJourney {
  static final Map<AppUiStyle, NowPlayingOpener> _openers = {};

  /// Set by the player bar: the style-agnostic expanded player.
  static NowPlayingOpener? fallback;

  static NowPlayingEntry? lastEntry;
  static AppUiStyle? lastStyle;
  static DateTime? lastOpenedAt;

  /// A second tap while the first sheet is animating in is ignored, so a
  /// double tap cannot stack two players over the same song.
  static const debounce = Duration(milliseconds: 450);

  static void register(AppUiStyle style, NowPlayingOpener opener) {
    _openers[style] = opener;
  }

  static bool isRegistered(AppUiStyle style) => _openers.containsKey(style);

  static bool get isAvailable => fallback != null || _openers.isNotEmpty;

  /// True while a tap would be swallowed by [debounce].
  static bool get justOpened {
    final at = lastOpenedAt;
    return at != null && DateTime.now().difference(at) < debounce;
  }

  /// Opens Now Playing for the active song. Returns false when the tap is too
  /// soon after the last one, nothing is playing, or no opener exists yet.
  static bool open(
    BuildContext context, {
    NowPlayingEntry entry = NowPlayingEntry.miniPlayer,
    NowPlayingCoverOrigin? origin,
    NowPlayingOpener? opener,
  }) {
    if (!context.mounted) return false;
    if (justOpened) return false;
    final style = context.read<SettingsService>().uiStyle;
    final resolved = opener ?? _openers[style] ?? fallback;
    if (resolved == null) return false;
    if (context.read<AudioPlayerService>().currentTrack == null) return false;
    lastOpenedAt = DateTime.now();
    lastEntry = entry;
    lastStyle = style;
    resolved(context, origin);
    return true;
  }

  /// Opens from a cover that was just pressed, so every surface that shows
  /// artwork starts the reveal in the same place.
  static bool openFromCover(
    BuildContext context, {
    required BuildContext? cover,
    required String trackId,
    double radius = 12,
    NowPlayingEntry entry = NowPlayingEntry.trackCover,
    NowPlayingOpener? opener,
  }) {
    final origin = NowPlayingCoverOrigin.capture(cover, trackId, radius);
    return open(context, entry: entry, origin: origin, opener: opener);
  }

  /// Plays a song, then opens Now Playing once it is the active track, so the
  /// sheet never shows the previous song. Gives up after two seconds, and
  /// skips the sheet if the surface was left in the meantime.
  static Future<bool> playAndOpen(
    BuildContext context, {
    required String trackId,
    required VoidCallback play,
    NowPlayingEntry entry = NowPlayingEntry.trackCover,
    NowPlayingCoverOrigin? origin,
    NowPlayingOpener? opener,
  }) async {
    final player = context.read<AudioPlayerService>();
    final route = ModalRoute.of(context);
    final ready = Completer<bool>();
    void onTrackChanged() {
      if (!ready.isCompleted && player.currentTrack?.id == trackId) {
        ready.complete(true);
      }
    }

    player.addListener(onTrackChanged);
    try {
      play();
      onTrackChanged();
    } catch (_) {
      player.removeListener(onTrackChanged);
      rethrow;
    }
    final found = await ready.future
        .timeout(const Duration(seconds: 2), onTimeout: () => false)
        .whenComplete(() => player.removeListener(onTrackChanged));
    if (!found || !context.mounted || player.currentTrack?.id != trackId) {
      return false;
    }
    if (route != null && !route.isCurrent) return false;
    return open(context, entry: entry, origin: origin, opener: opener);
  }
}
