import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/aurora_icons.dart';
import '../../../core/models/player_controls.dart';

class PlayerShortcuts extends StatelessWidget {
  const PlayerShortcuts({
    super.key, required this.items, required this.color, required this.onAction,
    this.style = AppUiStyle.liquid, this.liked = false,
    this.onFavourite, this.onAdd, this.onOutput,
  });

  final List<ExtraControl> items;
  final Color color;
  final AppUiStyle style;
  final bool liked;
  final VoidCallback? onFavourite, onAdd, onOutput;
  final ValueChanged<ExtraControl> onAction;

  @override
  Widget build(BuildContext context) {
    final aurora = style == AppUiStyle.aurora;
    final mornye = style == AppUiStyle.mornye;
    final buttons = <Widget>[
        for (final action in items)
          IconButton(
            key: ValueKey('shortcut-${action.id}'),
            tooltip: switch (action) {
              ExtraControl.lyrics => AppStrings.of(context).lyrics,
              ExtraControl.queue => AppStrings.of(context).queue,
              _ => action.label,
            },
            color: color,
            onPressed: () => onAction(action),
            icon: Icon(switch (action) {
              ExtraControl.lyrics => aurora ? Broken.message_text : mornye ? CupertinoIcons.quote_bubble : Icons.lyrics_outlined,
              ExtraControl.queue => aurora ? Broken.row_vertical : mornye ? Icons.format_list_bulleted_rounded : Icons.queue_music,
              ExtraControl.timer => Icons.bedtime_outlined,
              ExtraControl.stats => Icons.info_outline,
            }, size: 23),
          ),
    ];
    buttons.insertAll((buttons.length + 1) ~/ 2, [
      if (onFavourite != null)
        IconButton(
          tooltip: 'Favourite', isSelected: liked, onPressed: onFavourite,
          icon: Icon(liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? Theme.of(context).colorScheme.primary : color, size: 30),
        ),
      if (onAdd != null)
        IconButton(tooltip: AppStrings.of(context).addToLibrary, onPressed: onAdd,
          icon: Icon(CupertinoIcons.text_badge_plus, color: color)),
      if (onOutput != null)
        IconButton(tooltip: 'Audio output', onPressed: onOutput,
          icon: Icon(Icons.airplay_rounded, color: color)),
    ]);
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Center(child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: buttons.length * 92.0),
      child: SizedBox(width: double.infinity, child: Wrap(
        alignment: WrapAlignment.spaceAround,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: buttons,
      )),
    ));
  }
}
