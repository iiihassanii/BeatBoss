import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/utils/app_toast.dart';

/// Pass the displayed order, including any active sort or offline filter.
class PlaylistSelectionButton extends StatelessWidget {
  const PlaylistSelectionButton({super.key, required this.tracks, this.compact = false});

  final List<Track> tracks;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final label = ar ? 'تحديد الأغاني' : 'Select tracks';
    const icon = Icon(Icons.checklist_rounded);
    Future<void> open() async {
      FocusScope.of(context).unfocus();
      final entries = List<Track>.unmodifiable(tracks);
      final result = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => _SelectionPage(entries: entries)),
      );
      if (context.mounted && result != null) AppToast.show(context, result);
    }

    return compact
        ? IconButton(tooltip: label, icon: icon, onPressed: tracks.isEmpty ? null : open)
        : TextButton.icon(label: Text(label), icon: icon, onPressed: tracks.isEmpty ? null : open);
  }
}

class _SelectionPage extends StatefulWidget {
  const _SelectionPage({required this.entries});
  final List<Track> entries;

  @override
  State<_SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<_SelectionPage> {
  // Occurrence indices into a frozen view keep repeated tracks independent.
  final _picked = <int>{};
  bool _busy = false;
  String? _error;

  Future<void> _apply(bool play, bool ar) async {
    if (_busy || _picked.isEmpty) return;
    final player = context.read<AudioPlayerService>();
    final order = _picked.toList()..sort();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (play) {
        await player.playAll([for (final index in order) widget.entries[index]]);
      } else {
        // Only retry unfinished entries if a later append fails.
        for (final index in order) {
          if (!mounted) return;
          await player.addToQueue(widget.entries[index]);
          _picked.remove(index);
        }
      }
      if (!mounted) return;
      final message = play
          ? (ar ? 'تم إرسال المحدد للتشغيل' : 'Selection sent to player')
          : (ar ? 'أُضيف إلى الطابور: ${order.length}' : 'Added to queue: ${order.length}');
      setState(() => _busy = false);
      Navigator.of(context).pop(message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = play
            ? (ar ? 'تعذّر تشغيل الأغاني المحددة' : 'Could not play selection')
            : (ar ? 'لم تكتمل الإضافة. العناصر المتبقية ما زالت محددة.'
                : 'Could not finish adding. Remaining tracks are still selected.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final total = widget.entries.length;
    final all = _picked.length == total;
    final enabled = !_busy && _picked.isNotEmpty;
    final shuffle = context.select<AudioPlayerService, bool>((p) => p.shuffleEnabled);
    return PopScope<String>(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_busy,
          title: Semantics(
            liveRegion: true,
            child: Text(ar ? 'المحدد: ${_picked.length} / $total'
                : '${_picked.length} of $total selected'),
          ),
          actions: [
            IconButton(
              tooltip: all ? (ar ? 'إلغاء تحديد الكل' : 'Deselect all')
                  : (ar ? 'تحديد الكل' : 'Select all'),
              icon: Icon(all ? Icons.deselect : Icons.select_all),
              onPressed: _busy ? null : () => setState(() {
                if (all) {
                  _picked.clear();
                } else {
                  _picked.addAll(Iterable<int>.generate(total));
                }
              }),
            ),
          ],
        ),
        body: SafeArea(child: Column(children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView.builder(
              itemCount: total,
              itemBuilder: (_, index) {
                final track = widget.entries[index];
                return CheckboxListTile(
                  key: ValueKey(index),
                  value: _picked.contains(index),
                  selected: _picked.contains(index),
                  title: Text('${index + 1}. ${track.title}'),
                  subtitle: Text(track.artist),
                  onChanged: _busy ? null : (checked) => setState(() {
                    if (checked == true) {
                      _picked.add(index);
                    } else {
                      _picked.remove(index);
                    }
                  }),
                );
              },
            ),
          ),
          if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.playlist_add),
                  label: Text(ar ? 'إضافة للطابور' : 'Add to queue'),
                  onPressed: enabled ? () => _apply(false, ar) : null,
                ),
                FilledButton.icon(
                  icon: Icon(shuffle ? Icons.shuffle : Icons.play_arrow),
                  label: Text(shuffle
                      ? (ar ? 'تشغيل عشوائي للمحدد' : 'Shuffle selected')
                      : (ar ? 'تشغيل المحدد' : 'Play selected')),
                  onPressed: enabled ? () => _apply(true, ar) : null,
                ),
              ],
            ),
          ),
        ])),
      ),
    );
  }
}
