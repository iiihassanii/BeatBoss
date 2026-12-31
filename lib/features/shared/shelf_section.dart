import 'shelf_presentation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/monolith_theme.dart';
import 'horizontal_scroll_wrapper.dart';

/// A titled, horizontally scrolling row of cards, with an optional "See all".
class ShelfSection extends StatelessWidget {
  final String title;
  final bool preserveTitleCase;
  final String? subtitle;
  final VoidCallback? onSeeAll;
  final List<Widget> children;

  /// Height of the row. Must fit the tallest child.
  final double height;
  final double itemWidth;
  final double spacing;

  const ShelfSection({
    super.key,
    required this.title,
    this.preserveTitleCase = false,
    this.subtitle,
    this.onSeeAll,
    required this.children,
    this.height = 210,
    this.itemWidth = 150,
    this.spacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    final uiStyle =
        context.select<SettingsService, AppUiStyle>((s) => s.uiStyle);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMonolith = uiStyle == AppUiStyle.monolith;

    final scope = ShelfPresentation.of(context);
    final mode = scope?.mode ?? ShelfMode.original;
    Widget buildItems(int count) {
      if (mode != ShelfMode.original) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(isMonolith && !preserveTitleCase
                ? title.toUpperCase() : title,
                style: Theme.of(context).textTheme.titleLarge)),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: Text(AppStrings.of(context).seeAll)),
          ]),
          if (subtitle != null) Text(subtitle!),
          const SizedBox(height: 10),
          if (mode == ShelfMode.list)
            for (var i = 0; i < count; i++) children[i]
          else
            LayoutBuilder(builder: (context, bounds) {
              final columns = ((bounds.maxWidth + spacing) / (132 + spacing))
                  .floor().clamp(1, 6).toInt();
              final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(spacing: spacing, runSpacing: spacing, children: [
                for (var i = 0; i < count; i++) SizedBox(width: width, child: children[i]),
              ]);
            }),
        ]);
      }
      return HorizontalScrollWrapper(
      title: isMonolith && !preserveTitleCase ? title.toUpperCase() : title,
      subtitle: subtitle,
      titleStyle: isMonolith
          ? MonolithTheme.displayStyle(
              isDark: isDark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            )
          : const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      itemWidth: itemWidth,
      itemSpacing: spacing,
      listHeight: height,
      trailing: onSeeAll == null
          ? null
          : TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.labelAccent(
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
              child: Text(AppStrings.of(context).seeAll),
            ),
      builder: (context, controller) => ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, __) => SizedBox(width: spacing),
        itemBuilder: (_, i) => children[i],
      ),
      );
    }

    final limit = scope?.limit ?? 0;
    if (limit == 0 && mode == ShelfMode.original) return buildItems(children.length);
    return ShelfWindow(key: ValueKey((title, mode)), total: children.length,
        limit: limit == 0 ? 6 : limit, builder: buildItems);
  }
}
