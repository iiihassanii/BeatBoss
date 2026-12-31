import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/models.dart';
import '../../../core/models/player_controls.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../core/services/settings_service.dart';

class CoverWithLyrics extends StatelessWidget {
  const CoverWithLyrics({
    super.key,
    required this.child,
    this.preview,
    this.insets = const EdgeInsets.all(10),
  });

  final Widget child;
  final CoverLyrics? preview;
  final EdgeInsets insets;

  static final _sample = [
    for (final line in ['The city falls quiet', 'We follow the last light',
      'Past the river bend', 'Another day begins'])
      LyricLine(timestamp: Duration.zero, text: line, hasTimestamp: true),
  ];

  @override
  Widget build(BuildContext context) {
    final mode = preview ?? context.select<SettingsService, CoverLyrics>((s) => s.coverLyrics);
    if (mode == CoverLyrics.hidden) return child;
    final (lines, current) = preview != null ? (_sample, 1)
        : context.select<AudioPlayerService, (List<LyricLine>, int)>(
            (p) => (p.lyrics, p.currentLyricIndex));
    if (lines.isEmpty) return child;
    final timed = current >= 0 && current < lines.length && lines[current].hasTimestamp;
    final full = mode == CoverLyrics.full;
    if (!timed && !full) return child;
    final extent = MediaQuery.textScalerOf(context).scale(16) * 2.8 + 12;
    final start = mode == CoverLyrics.inline && current > 0 ?
        (current - 1).clamp(0, (lines.length - 3).clamp(0, lines.length)).toInt() : current;
    final end = (start + (mode == CoverLyrics.inline ? 3 : 1))
        .clamp(0, lines.length).toInt();

    Widget line(int i) {
      final active = timed && current == i;
      return Semantics(selected: active, child: Center(
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(lines[i].text, textAlign: TextAlign.center,
              maxLines: full && !timed ? null : 2,
              overflow: full && !timed ? TextOverflow.visible : TextOverflow.ellipsis,
              style: TextStyle(color: active || !timed ? Colors.white : Colors.white70,
                fontSize: 16, height: 1.25, fontWeight: active ? FontWeight.w800 : FontWeight.w500))),
      ));
    }

    return Stack(fit: StackFit.passthrough, alignment: Alignment.center, children: [
      child,
      Positioned.fill(child: IgnorePointer(ignoring: !full, child: Padding(
        padding: insets,
        child: Align(
          alignment: full ? Alignment.center : const Alignment(0, .42),
          child: ClipRRect(borderRadius: BorderRadius.circular(16),
            child: ColoredBox(color: const Color(0xC9000000),
              child: full
                ? LayoutBuilder(builder: (context, bounds) {
                    final pad = timed
                        ? ((bounds.maxHeight - extent) / 2).clamp(0.0, bounds.maxHeight).toDouble()
                        : 10.0;
                    return _FollowingLines(
                      key: ObjectKey(lines),
                      current: timed ? current : 0, extent: extent,
                      builder: (controller) => ListView.builder(
                        primary: false,
                        controller: controller,
                        padding: EdgeInsets.symmetric(vertical: pad),
                        itemExtent: timed ? extent : null,
                        itemCount: lines.length,
                        itemBuilder: (_, i) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: preview != null || !lines[i].hasTimestamp ? null :
                              () => context.read<AudioPlayerService>().seekToLyric(i),
                          child: line(i)),
                      ),
                    );
                  })
                : FittedBox(fit: BoxFit.scaleDown, child: SizedBox(
                    width: 260, child: Column(mainAxisSize: MainAxisSize.min,
                      children: [for (var i = start; i < end; i++) line(i)]))),
            ),
          ),
        ),
      ))),
    ]);
  }
}

class _FollowingLines extends StatefulWidget {
  const _FollowingLines({super.key, required this.current, required this.extent, required this.builder});
  final int current;
  final double extent;
  final Widget Function(ScrollController) builder;

  @override
  State<_FollowingLines> createState() => _FollowingLinesState();
}

class _FollowingLinesState extends State<_FollowingLines> {
  late final controller = ScrollController(
      keepScrollOffset: false, initialScrollOffset: widget.current * widget.extent);
  DateTime? resume;

  @override
  void didUpdateWidget(_FollowingLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current == widget.current && oldWidget.extent == widget.extent) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !controller.hasClients || (resume?.isAfter(DateTime.now()) ?? false)) return;
      final target = (widget.current * widget.extent)
          .clamp(0.0, controller.position.maxScrollExtent).toDouble();
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpTo(target);
      } else {
        controller.animateTo(target, duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollUpdateNotification>(
    onNotification: (note) {
      if (note.dragDetails != null) resume = DateTime.now().add(const Duration(seconds: 4));
      return false;
    },
    child: widget.builder(controller),
  );
}
