import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../services/settings_service.dart';

/// Feedback only for explicit gestures, never background playback changes.
abstract final class BeatBossHaptics {
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static void tap(SettingsService? settings) {
    if (isSupported && settings?.hapticFeedback == true) {
      unawaited(switch (settings!.hapticStrength) {
        'light' => HapticFeedback.lightImpact(),
        'medium' => HapticFeedback.mediumImpact(),
        'heavy' => HapticFeedback.heavyImpact(),
        _ => HapticFeedback.selectionClick(),
      });
    }
  }
}
