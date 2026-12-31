import 'dart:ui' show ImageFilter;
import 'beatboss_motion.dart';

import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/models/mobile_navigation.dart';
import '../../core/models/start_page.dart';
import '../../core/theme/app_theme.dart';

class MobileDock extends StatelessWidget {
  const MobileDock({
    super.key,
    required this.config,
    required this.active,
    required this.onTap,
  });

  final MobileNavigation config;
  final int active;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = AppTheme.labelAccent(colors.primary, colors.surface);
    final s = AppStrings.of(context);
    final style = config.style;
    final glass = style == DockStyle.glass;
    final floating = glass || style == DockStyle.pill;
    final mono = style == DockStyle.monolith;
    final minimalist = style == DockStyle.minimal;
    final radius = BorderRadius.circular(floating ? 36 : 0);
    final blur = glass && !MotionScope.opaqueSurfaces(context) &&
        !MediaQuery.disableAnimationsOf(context);

    Widget item(StartPage page) {
      final selected = page.screen == active;
      final label = switch (page) {
        StartPage.home => s.home,
        StartPage.settings => s.settings,
        StartPage.library => s.library,
        StartPage.search => s.search,
      };
      final icon = switch (page) {
        StartPage.home => Icons.home_rounded,
        StartPage.settings => Icons.settings_rounded,
        StartPage.library => Icons.library_music_rounded,
        StartPage.search => Icons.search_rounded,
      };
      final color = !selected ? colors.onSurfaceVariant :
          mono ? colors.surface : accent;
      return Expanded(child: Semantics(
        selected: selected, button: true, label: label,
        onTap: () => onTap(page.screen),
        child: ExcludeSemantics(child: Tooltip(message: label, child: InkWell(
          onTap: () => onTap(page.screen),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            decoration: BoxDecoration(
              color: selected && mono ? colors.onSurface :
                  selected && floating ? accent.withValues(alpha: glass ? .20 : .12) : null,
              borderRadius: radius,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (minimalist) Container(width: 18, height: 3,
                margin: const EdgeInsets.only(bottom: 4),
                color: selected ? accent : Colors.transparent),
              Icon(icon, size: config.iconSize.toDouble(), color: color),
              if (style != DockStyle.icons && !minimalist)
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color, fontSize: config.labelSize.toDouble())),
              if (style == DockStyle.icons)
                Container(width: 5, height: 5, decoration: BoxDecoration(
                    shape: BoxShape.circle, color: selected ? accent : Colors.transparent)),
            ]),
          ),
        ))),
      ));
    }

    Widget body = Material(
      color: blur ? colors.surface.withValues(alpha: .78) : colors.surface,
      shape: RoundedRectangleBorder(borderRadius: radius,
        side: floating || mono ? BorderSide(color: colors.outlineVariant) : BorderSide.none),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: EdgeInsets.all(floating ? 4 : 0),
        child: Row(children: [for (final page in config.tabs) item(page)])),
    );
    if (blur) {
      body = ClipRRect(borderRadius: radius,
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: body));
    }
    return Padding(padding: floating ? const EdgeInsets.fromLTRB(12, 4, 12, 8)
        : EdgeInsets.zero, child: body);
  }
}
