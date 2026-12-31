import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/player_controls.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../lyrics/lyrics_screen.dart';
import '../../queue/queue_screen.dart';
import '../audio_stats_dialog.dart';
import 'player_shortcuts.dart';
import 'sleep_timer_sheet.dart';

class LivePlayerShortcuts extends StatelessWidget {
  const LivePlayerShortcuts({
    super.key, required this.color, this.liked = false,
    this.onFavourite, this.onAdd, this.onOutput,
  });

  final Color color;
  final bool liked;
  final VoidCallback? onFavourite, onAdd, onOutput;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return PlayerShortcuts(
      style: settings.uiStyle, items: settings.extraControls, color: color,
      liked: liked, onFavourite: onFavourite, onAdd: onAdd, onOutput: onOutput,
      onAction: (action) => runPlayerShortcut(context, action),
    );
  }
}

void runPlayerShortcut(BuildContext context, ExtraControl action) {
  final settings = context.read<SettingsService>();
  switch (action) {
    case ExtraControl.lyrics:
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: settings.uiStyle.hasReferenceLyrics,
        builder: (_) => const LyricsScreen(),
      );
      break;
    case ExtraControl.queue:
      QueueScreen.open(context);
      break;
    case ExtraControl.timer:
      showSleepTimerSheet(context);
      break;
    case ExtraControl.stats:
      showAudioStatsDialog(context);
      break;
  }
}
