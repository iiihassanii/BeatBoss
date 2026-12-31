import 'package:flutter/material.dart';

import '../../../core/theme/reference_theme.dart';
import '../../shared/universal_image.dart';

class ReferenceCover extends StatelessWidget {
  const ReferenceCover({super.key, required this.url, this.radius = 12});

  final String url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: ReferenceTheme.nightPanel,
      child:
          Center(child: Icon(Icons.album_outlined, color: ReferenceTheme.mint)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.expand(
        child: url.isEmpty
            ? fallback
            : AppArtworkImage(
                imageUrl: url, errorWidget: (_, __, ___) => fallback),
      ),
    );
  }
}

class ReferenceIconButton extends StatelessWidget {
  const ReferenceIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.outline,
    this.selected = false,
    this.primary = false,
    this.busy = false,
    this.width = 46,
    this.height = 46,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool outline;
  final bool selected;
  final bool primary;
  final bool busy;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(primary ? 20 : 14);
    final background = outline
        ? (primary
            ? ReferenceTheme.ink
            : selected
                ? ReferenceTheme.lime
                : Colors.white)
        : (primary ? ReferenceTheme.mint : ReferenceTheme.nightPanel);
    final foreground = outline
        ? (primary ? ReferenceTheme.lime : ReferenceTheme.ink)
        : (primary
            ? ReferenceTheme.night
            : selected
                ? ReferenceTheme.mint
                : Colors.white);
    return DecoratedBox(
      decoration: outline
          ? ReferenceTheme.outline(
              color: background, radius: primary ? 20 : 14, depth: 3)
          : BoxDecoration(color: background, borderRadius: shape),
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          width: width,
          height: height,
          child: IconButton(
            onPressed: onPressed,
            tooltip: label,
            style: IconButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: shape),
              foregroundColor: foreground,
              padding: EdgeInsets.zero,
            ),
            icon: busy
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: foreground))
                : Icon(icon, size: primary ? 35 : 24),
          ),
        ),
      ),
    );
  }
}

/// The Outline Pop dock uses the same tabs and navigation callback as AppShell.
class OutlineBottomNav extends StatelessWidget {
  const OutlineBottomNav(
      {super.key,
      required this.activeIndex,
      required this.onTap,
      required this.labels,
      required this.bottomInset,
      required this.background});

  final int activeIndex;
  final ValueChanged<int> onTap;
  final List<String> labels;
  final double bottomInset;
  final Color background;

  @override
  Widget build(BuildContext context) {
    Widget tile(int index, IconData icon, {bool search = false}) {
      final selected = activeIndex == index;
      final label = labels[index];
      return Semantics(
        selected: selected,
        button: true,
        label: label,
        onTap: () => onTap(index),
        child: ExcludeSemantics(
            child: Tooltip(
          message: label,
          child: InkWell(
            onTap: () => onTap(index),
            borderRadius: BorderRadius.circular(30),
            child: Ink(
              decoration: BoxDecoration(
                  color: selected ? ReferenceTheme.lime : Colors.transparent,
                  borderRadius: BorderRadius.circular(30)),
              child: Center(
                  child: search
                      ? Icon(icon, color: ReferenceTheme.ink, size: 25)
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(icon, color: ReferenceTheme.ink, size: 22),
                          const SizedBox(height: 2),
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: ReferenceTheme.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10)),
                        ])),
            ),
          ),
        )),
      );
    }

    return ColoredBox(
      color: background,
      child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 5, 18, 12 + bottomInset),
            child: SizedBox(
                height: 52,
                child: Row(children: [
                  Expanded(
                      child: DecoratedBox(
                    decoration: ReferenceTheme.outline(radius: 31, depth: 3),
                    child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Material(
                          color: Colors.transparent,
                          child: Row(children: [
                            Expanded(child: tile(0, Icons.home_outlined)),
                            Expanded(
                                child: tile(1, Icons.library_music_rounded)),
                            Expanded(child: tile(2, Icons.settings_outlined)),
                          ]),
                        )),
                  )),
                  const SizedBox(width: 9),
                  SizedBox.square(
                      dimension: 52,
                      child: DecoratedBox(
                        decoration:
                            ReferenceTheme.outline(radius: 31, depth: 3),
                        child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: Material(
                              color: Colors.transparent,
                              child:
                                  tile(3, Icons.search_rounded, search: true),
                            )),
                      )),
                ])),
          )),
    );
  }
}
