import 'package:flutter/material.dart';

import '../../../core/models/player_controls.dart';

class PlayerShortcuts extends StatelessWidget {
  const PlayerShortcuts({
    super.key, required this.items, required this.color, required this.onAction,
  });

  final List<ExtraControl> items;
  final Color color;
  final ValueChanged<ExtraControl> onAction;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Center(child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: items.length * 92.0),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        for (final action in items)
          IconButton(
            key: ValueKey('shortcut-${action.id}'),
            tooltip: action.label,
            color: color,
            onPressed: () => onAction(action),
            icon: Icon(switch (action) {
              ExtraControl.lyrics => Icons.lyrics_outlined,
              ExtraControl.queue => Icons.queue_music,
              ExtraControl.timer => Icons.bedtime_outlined,
              ExtraControl.stats => Icons.info_outline,
            }, size: 23),
          ),
      ]),
    ));
  }
}
