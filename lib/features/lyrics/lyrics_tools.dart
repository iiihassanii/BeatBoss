import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../../core/services/imported_lyrics.dart';

String _fold(String text) => text.toLowerCase()
    .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
    .replaceAll(RegExp(r'\s+'), ' ').trim();

/// Only nonempty text spans can be changed. Metadata, word timing, repeated
/// cues, separators and original line endings stay in the untouched source.
class ImportedLyricsDraft {
  ImportedLyricsDraft(this.source) {
    final tags = RegExp(r'\[[^\]\r\n]*\]|<\d+:\d+\.?\d*>');
    for (final line in RegExp(r'[^\r\n]+').allMatches(source)) {
      final raw = line.group(0)!;
      final spans = <({int start, int end})>[];
      var cursor = 0;
      void addUntil(int end) {
        final text = raw.substring(cursor, end);
        final clean = text.trim();
        if (clean.isEmpty) return;
        final start = line.start + cursor + text.indexOf(clean);
        spans.add((start: start, end: start + clean.length));
      }

      for (final tag in tags.allMatches(raw)) {
        addUntil(tag.start);
        cursor = tag.end;
      }
      addUntil(raw.length);
      if (spans.isNotEmpty) {
        _lines.add(spans);
        _labels.add(raw.substring(0, spans.first.start - line.start).trim());
      }
    }
  }

  final String source;
  final _lines = <List<({int start, int end})>>[];
  final _labels = <String>[];
  final _changes = <int, String>{};

  int get length => _lines.length;
  bool get changed => _changes.isNotEmpty;
  String cue(int row) => _labels[row];
  List<String> words(int row) => [
    for (final span in _lines[row])
      _changes[span.start] ?? source.substring(span.start, span.end),
  ];

  static bool valid(String input) => input.trim().isNotEmpty &&
      !RegExp(r'[\r\n\x00]|\[\d+:\d|<\d+:\d').hasMatch(input);

  void update(int row, List<String> values) {
    final spans = _lines[row];
    if (values.length != spans.length || !values.every(valid)) {
      throw const FormatException();
    }
    for (var i = 0; i < spans.length; i++) {
      final span = spans[i];
      final value = values[i].trim();
      if (value == source.substring(span.start, span.end)) {
        _changes.remove(span.start);
      } else {
        _changes[span.start] = value;
      }
    }
  }

  String render() {
    if (!changed) return source;
    final output = StringBuffer();
    var cursor = 0;
    for (final row in _lines) {
      for (final span in row) {
        final value = _changes[span.start];
        if (value == null) continue;
        output.write(source.substring(cursor, span.start));
        output.write(value);
        cursor = span.end;
      }
    }
    output.write(source.substring(cursor));
    return output.toString();
  }
}

/// Returns the source index even when the displayed list is filtered.
/// The lyrics screen verifies the source is still current before seeking.
class LyricsFinder extends StatefulWidget {
  const LyricsFinder({super.key, required this.lines, this.display});
  final List<LyricLine> lines;
  final List<String>? display;

  @override
  State<LyricsFinder> createState() => _LyricsFinderState();
}

class _LyricsFinderState extends State<LyricsFinder> {
  String query = '';

  String display(int i) {
    final text = widget.display;
    return text != null && i < text.length && text[i].trim().isNotEmpty
        ? text[i] : widget.lines[i].text;
  }

  String time(Duration d) =>
      '${d.inMinutes}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final results = [
      for (var i = 0; i < widget.lines.length; i++)
        if (display(i).trim().isNotEmpty &&
            (query.isEmpty || _fold(display(i)).contains(query) ||
                _fold(widget.lines[i].text).contains(query))) i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'بحث في الكلمات' : 'Find in lyrics')),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: TextField(
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (v) => setState(() => query = _fold(v)),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: ar ? 'ابحث عن كلمة أو عبارة' : 'Search words or phrases',
              suffixText: '${results.length}',
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(child: results.isEmpty
            ? Center(child: Text(ar ? 'لا توجد نتائج' : 'No matching lines'))
            : ListView.builder(
                key: ValueKey(query),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final i = results[index];
                  final line = widget.lines[i];
                  final text = display(i);
                  return ListTile(
                    leading: Text(line.hasTimestamp ? time(line.timestamp) : '#${i + 1}'),
                    title: Text(text),
                    subtitle: text == line.text ? null : Text(line.text),
                    trailing: Icon(line.hasTimestamp
                        ? Icons.play_circle_outline : Icons.arrow_forward),
                    onTap: () => Navigator.of(context).pop(i),
                  );
                },
              )),
      ])),
    );
  }
}

class ImportedLyricsEditor extends StatefulWidget {
  const ImportedLyricsEditor({super.key, required this.track, required this.source});
  final Track track;
  final String source;

  @override
  State<ImportedLyricsEditor> createState() => _ImportedLyricsEditorState();
}

class _ImportedLyricsEditorState extends State<ImportedLyricsEditor> {
  late final draft = ImportedLyricsDraft(widget.source);
  bool saving = false;
  bool get ar => Localizations.localeOf(context).languageCode == 'ar';

  Future<void> editLine(int row) async {
    final parts = draft.words(row);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(builder: (ctx, update) {
        return AlertDialog(
          title: Text(ar ? 'تعديل السطر' : 'Edit line'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (draft.cue(row).isNotEmpty) Text(draft.cue(row)),
            for (var i = 0; i < parts.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextFormField(
                  initialValue: parts[i],
                  autofocus: i == 0,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLines: null,
                  decoration: InputDecoration(
                    labelText: parts.length > 1 ? '#${i + 1}' : null,
                    errorText: ImportedLyricsDraft.valid(parts[i]) ? null :
                        (ar ? 'أدخل نصاً دون توقيت' : 'Enter text without time tags'),
                  ),
                  onChanged: (text) => update(() => parts[i] = text),
                ),
              ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(
              onPressed: parts.every(ImportedLyricsDraft.valid)
                  ? () => Navigator.pop(ctx, true) : null,
              child: Text(ar ? 'تطبيق' : 'Apply'),
            ),
          ],
        );
      }),
    );
    if (mounted && accepted == true) setState(() => draft.update(row, parts));
  }

  Future<void> save() async {
    if (saving || !draft.changed) return;
    setState(() => saving = true);
    try {
      final saved = await ImportedLyrics.replaceIfCurrent(
          widget.track, widget.source, draft.render());
      if (!mounted) return;
      if (saved) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ar
            ? 'تغيّر المصدر. أعد فتح المحرر.'
            : 'The source changed. Reopen the editor.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
            ar ? 'تعذّر حفظ التعديلات' : 'Could not save edits.')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> discard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(ar ? 'تجاهل التغييرات؟' : 'Discard changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: Text(ar ? 'متابعة التعديل' : 'Keep editing')),
          TextButton(onPressed: () => Navigator.pop(dialog, true),
              child: Text(ar ? 'تجاهل' : 'Discard')),
        ],
      ),
    );
    if (mounted && confirmed == true) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: !saving && !draft.changed,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !saving) discard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(ar ? 'تعديل الكلمات' : 'Edit lyrics'),
          actions: [
            TextButton(onPressed: draft.changed && !saving ? save : null,
                child: Text(ar ? 'حفظ' : 'Save')),
          ],
        ),
        body: SafeArea(child: ListView.builder(
          itemCount: draft.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return ListTile(
                title: Text('${widget.track.title} · ${widget.track.artist}'),
                subtitle: Text(ar
                    ? 'تعديل نسخة التطبيق فقط. التوقيت والملف الأصلي محفوظان.'
                    : 'Edit the app copy. Timestamps and the original file stay intact.'),
              );
            }
            final row = index - 1;
            return ListTile(
              leading: Text('${row + 1}'),
              title: Text(draft.words(row).join(' ')),
              subtitle: draft.cue(row).isEmpty ? null : Text(draft.cue(row)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: saving ? null : () => editLine(row),
            );
          },
        )),
      ),
    );
  }
}
