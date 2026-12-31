import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/hive/hive_provider.dart';
import '../shared/continuity/player_surface.dart';

/// Explicit local snapshots only. Never put queue contents in theme profiles.
class SavedQueues extends StatefulWidget {
  const SavedQueues({super.key});

  @override
  State<SavedQueues> createState() => _SavedQueuesState();
}

class _SavedQueuesState extends State<SavedQueues> {
  late final Future<Box> storage = Hive.openBox('beatboss_saved_queues_v1');
  bool working = false;
  String query = '';

  String _normalize(String input) => input.trim().toLowerCase()
      .replaceAll(RegExp(r'[أإآ]'), 'ا').replaceAll(RegExp(r'[ً-ْـ]'), '');

  Future<void> _rename(Box box, int id, String title, bool ar) async {
    var draft = title;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
        scrollable: true,
        title: Text(ar ? 'تسمية النسخة' : 'Name this queue'),
        content: TextFormField(
          initialValue: title,
          autofocus: true,
          maxLength: 100,
          decoration: InputDecoration(labelText: ar ? 'الاسم' : 'Name'),
          onChanged: (value) => refresh(() => draft = value.trim()),
          onFieldSubmitted: (value) {
            if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          FilledButton(onPressed: draft.isEmpty || draft == title ? null
              : () => Navigator.pop(ctx, draft), child: Text(ar ? 'حفظ' : 'Save')),
        ],
      )),
    );
    if (result == null || !mounted) return;
    final current = box.get(id);
    if (current is! Map || current['title'] != title) return;
    await box.put(id, {...current, 'title': result});
  }

  Future<void> _run(Future<void> Function() work, bool ar) async {
    if (working) return;
    setState(() => working = true);
    try {
      await work();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ar ? 'تعذّر تنفيذ العملية' : 'Queue operation failed')));
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<bool> _confirm(String title, String detail, String action) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final private = context.select<SettingsService, bool>((s) => s.privateListening);
    final available = context.select<AudioPlayerService, bool>((p) =>
        p.currentIndex >= 0 && p.currentIndex < p.internalQueue.length);
    final player = context.read<AudioPlayerService>();
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'الطوابير المحفوظة' : 'Saved queues')),
      bottomNavigationBar: persistentPlayerBar,
      body: SafeArea(child: FutureBuilder<Box>(
        future: storage,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(ar ? 'التخزين غير متاح' : 'Storage unavailable'));
          }
          final box = snapshot.data;
          if (box == null) return const Center(child: CircularProgressIndicator());
          final term = _normalize(query);
          final ids = box.keys.whereType<int>().where((id) {
            if (term.isEmpty) return true;
            final value = box.get(id);
            return value is Map && _normalize(value['title']?.toString() ?? '').contains(term);
          }).toList()..sort((a,b) => b.compareTo(a));
          return ListView.builder(
            itemCount: ids.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(padding: const EdgeInsets.all(16), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: Text(ar ? 'حفظ الطابور الحالي' : 'Save current queue'),
                      onPressed: private || !available || working ? null : () => _run(() async {
                        final tracks = player.internalQueue;
                        final index = player.currentIndex;
                        if (index < 0 || index >= tracks.length ||
                            context.read<SettingsService>().privateListening) return;
                        await box.add({
                          'tracks': tracks.map((t) => t.toJson()).toList(),
                          'index': index,
                          'position': player.position.inMilliseconds,
                          'date': DateTime.now().millisecondsSinceEpoch,
                          'title': tracks[index].title,
                        });
                      }, ar),
                    ),
                    const SizedBox(height: 12),
                    Text(private
                        ? (ar ? 'الحفظ متوقف أثناء الاستماع الخاص.' : 'Saving disabled in private listening.')
                        : (ar ? 'يحفظ الترتيب والموضع على هذا الجهاز فقط، دون نسخ الصوت.'
                            : 'Save order and position on this device. Audio files are not copied.')),
                    if (box.isNotEmpty || query.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      TextField(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          labelText: ar ? 'البحث بالاسم' : 'Search by name',
                        ),
                        onChanged: (value) => setState(() => query = value),
                      ),
                    ],
                    if (term.isNotEmpty && ids.isEmpty)
                      Text(ar ? 'لا توجد نتائج' : 'No matching queues'),
                    if (term.isEmpty && ids.isEmpty) Padding(padding: const EdgeInsets.only(top: 24),
                        child: Text(ar ? 'لا توجد طوابير محفوظة' : 'No saved queues yet')),
                  ],
                ));
              }
              final id = ids[i - 1];
              final row = box.get(id);
              final data = row is Map ? row : const {};
              final entries = data['tracks'];
              final index = data['index'];
              final offset = data['position'];
              final stamp = data['date'];
              final title = data['title'] is String ? data['title'] as String : '—';
              final valid = entries is List && index is int && index >= 0 &&
                  index < entries.length && offset is int && offset >= 0;
              final date = stamp is int && stamp >= 0 && stamp < 8640000000000000
                  ? DateTime.fromMillisecondsSinceEpoch(stamp) : null;
              final locale = MaterialLocalizations.of(context);
              return ListTile(
                leading: const Icon(Icons.queue_play_next_rounded),
                title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text([
                  if (valid) '${(index as int) + 1}/${(entries as List).length}',
                  if (date != null) locale.formatShortDate(date),
                  if (date != null) locale.formatTimeOfDay(TimeOfDay.fromDateTime(date)),
                  if (!valid) ar ? 'غير متاح' : 'Unavailable',
                ].join(' · ')),
                onTap: !valid || working ? null : () => _run(() async {
                  final tracks = [
                    for (final item in entries as List)
                      Track.fromJson(Map<String, dynamic>.from(item as Map)),
                  ];
                  if (!await _confirm(title, ar
                      ? 'استبدال الطابور وبدء التشغيل بالترتيب المحفوظ؟ سيُلغى مؤقت النوم والخلط. استئناف الموضع يعتمد على المصدر.'
                      : 'Replace the queue and play in saved order? Shuffle and sleep timer will turn off. Position depends on source support.',
                      ar ? 'تشغيل' : 'Play')) return;
                  if (!mounted) return;
                  await player.restoreSavedQueue(tracks, index as int, Duration(milliseconds: offset as int));
                  if (mounted) Navigator.of(context).pop();
                }, ar),
                trailing: PopupMenuButton<String>(
                  enabled: !working,
                  tooltip: ar ? 'خيارات $title' : 'Options for $title',
                  itemBuilder: (_) => [
                    if (valid)
                      PopupMenuItem(value: 'rename', child: Text(ar ? 'إعادة التسمية' : 'Rename')),
                    PopupMenuItem(value: 'delete', child: Text(ar ? 'حذف النسخة' : 'Delete snapshot')),
                  ],
                  onSelected: (action) => _run(() async {
                    if (action == 'rename') {
                      await _rename(box, id, title, ar);
                      return;
                    }
                    if (await _confirm(title, ar ? 'حذف النسخة المحفوظة فقط؟' : 'Delete this saved copy only?',
                        ar ? 'حذف' : 'Delete')) await box.delete(id);
                  }, ar),
                ),
              );
            },
          );
        },
      )),
    );
  }
}
