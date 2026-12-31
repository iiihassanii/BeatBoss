import 'package:flutter/material.dart';

enum ShelfMode { original, grid, list }

/// A section-local override. Outside the six customizable Home layouts
/// every shelf and its cards continue to use their native presentation.
class ShelfPresentation extends InheritedWidget {
  const ShelfPresentation({super.key, required super.child,
      required this.mode, required this.limit});

  final ShelfMode mode;
  final int limit;

  static ShelfPresentation? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShelfPresentation>();

  @override
  bool updateShouldNotify(ShelfPresentation oldWidget) =>
      mode != oldWidget.mode || limit != oldWidget.limit;
}

/// Reveal additional items in batches rather than building a whole library
/// the first time a shelf is placed in a vertically scrolling Home list.
class ShelfWindow extends StatefulWidget {
  const ShelfWindow({super.key, required this.total, required this.limit,
      required this.builder});
  final int total;
  final int limit;
  final Widget Function(int) builder;

  @override
  State<ShelfWindow> createState() => _ShelfWindowState();
}

class _ShelfWindowState extends State<ShelfWindow> {
  int extra = 0;

  @override
  void didUpdateWidget(ShelfWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.limit != oldWidget.limit || widget.total != oldWidget.total) {
      extra = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final shown = (widget.limit + extra).clamp(0, widget.total).toInt();
    final more = shown < widget.total;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      widget.builder(shown),
      if (widget.limit < widget.total)
        Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(
          onPressed: () => setState(() => extra = more ? extra + widget.limit : 0),
          child: Text(more
              ? (ar ? 'عرض المزيد ($shown/${widget.total})' : 'Show more ($shown/${widget.total})')
              : (ar ? 'عرض أقل' : 'Show less')),
        )),
    ]);
  }
}
