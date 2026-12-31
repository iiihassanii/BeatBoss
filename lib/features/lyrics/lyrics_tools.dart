import 'dart:convert' show utf8;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/imported_lyrics.dart';
import '../../core/utils/platform_helper.dart';

String _fold(String text) => text.toLowerCase()
    .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
    .replaceAll(RegExp(r'\s+'), ' ').trim();

/// Keep source offsets stable while editing text and cue timings. A line shift
/// moves all repeats and word cues together. An offset of zero restores the
/// exact original tag spelling, even when line endings and precision vary.
typedef _Cue = ({int start, int end, int ms});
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
        _cues.add(_parseCues(raw, line.start));
        _lines.add(spans);
        _labels.add(raw.substring(0, spans.first.start - line.start).trim());
      }
    }
  }

  static List<_Cue> _parseCues(String raw, int base) {
    final result = <_Cue>[];
    final first = RegExp(r'^\s*\[(\d+):(\d+\.?\d*)\]').firstMatch(raw);
    if (first == null) return result;
    final tag = RegExp(r'\[(\d+):(\d+\.?\d*)\]|<(\d+):(\d+\.?\d*)>');
    int cursor = 0;
    for (final match in tag.allMatches(raw)) {
      // Only the leading run of square brackets is an LRC line timestamp.
      if (match[1] != null && raw.substring(cursor, match.start).trim().isNotEmpty) {
        return const [];
      }
      final minutes = int.tryParse((match[1] ?? match[3])!);
      final seconds = double.tryParse((match[2] ?? match[4])!);
      if (minutes == null || minutes > 999999 ||
          seconds == null || !seconds.isFinite || seconds >= 60) return const [];
      result.add((start: base + match.start + 1, end: base + match.end - 1,
          ms: minutes * 60000 + (seconds * 1000).round()));
      cursor = match.end;
    }
    return result;
  }

  static String formatTime(int ms) =>
      '${(ms ~/ 60000).toString().padLeft(2, '0')}:'
      '${(ms ~/ 1000 % 60).toString().padLeft(2, '0')}.'
      '${(ms % 1000).toString().padLeft(3, '0')}';

  final _cues = <List<_Cue>>[];
  final _shifts = <int, int>{};
  int shift(int row) => _shifts[row] ?? 0;
  int? originalTime(int row) => _cues[row].isEmpty ? null : _cues[row].first.ms;

  bool canShift(int row, int delta) => _cues[row].isNotEmpty &&
      _cues[row].every((tag) => tag.ms + delta >= 0 && tag.ms + delta < 60000000000);

  void setShift(int row, int delta) {
    if (!canShift(row, delta)) throw const FormatException();
    if (delta == 0) {
      _shifts.remove(row);
    } else {
      _shifts[row] = delta;
    }
  }

  final String source;
  final _lines = <List<({int start, int end})>>[];
  final _labels = <String>[];
  final _changes = <int, String>{};

  int get length => _lines.length;
  bool get changed => _changes.isNotEmpty || _shifts.isNotEmpty;
  String cue(int row) => shift(row) == 0 ? _labels[row] :
      '[${formatTime(originalTime(row)! + shift(row))}]  '
      '(${shift(row) > 0 ? '+' : ''}${shift(row)} ms)';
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
    final edits = <({int start, int end, String value})>[];
    for (var row = 0; row < _lines.length; row++) {
      final delta = shift(row);
      if (delta != 0) {
        for (final cue in _cues[row]) {
          edits.add((start: cue.start, end: cue.end, value: formatTime(cue.ms + delta)));
        }
      }
      for (final span in _lines[row]) {
        final value = _changes[span.start];
        if (value != null) edits.add((start: span.start, end: span.end, value: value));
      }
    }
    edits.sort((a, b) => a.start.compareTo(b.start));
    for (final edit in edits) {
      output.write(source.substring(cursor, edit.start));
      output.write(edit.value);
      cursor = edit.end;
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
  bool finding = false;
  String needle = '';
  final _index = <int, String>{};
  final _matches = <int>[];
  int _cursor = 0;

  // Index the editable draft, never the serialized LRC tags. A hit always
  // points to the source row, including when a chorus occurs several times.
  void _find(String value, {int? keepRow}) {
    needle = _fold(value);
    _matches.clear();
    _cursor = 0;
    if (needle.isEmpty) return;
    for (var i = 0; i < draft.length; i++) {
      final text = _index.putIfAbsent(i, () => _fold(draft.words(i).join(' ')));
      if (text.contains(needle)) _matches.add(i);
    }
    if (keepRow != null) {
      final next = _matches.indexWhere((row) => row >= keepRow);
      if (next >= 0) _cursor = next;
    }
  }

  void _step(int delta) {
    if (_matches.length < 2) return;
    setState(() => _cursor = (_cursor + delta) % _matches.length);
  }

  void _toggleFind() {
    FocusScope.of(context).unfocus();
    setState(() {
      finding = !finding;
      _find('');
    });
  }

  Widget _line(int row, {bool active = false}) {
    final cue = draft.cue(row);
    return ListTile(
      key: ValueKey(row),
      selected: active,
      selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
      selectedColor: Theme.of(context).colorScheme.onSecondaryContainer,
      leading: Text('${row + 1}'),
      title: Text(draft.words(row).join(' ')),
      subtitle: cue.isEmpty ? null : Text(cue),
      trailing: const Icon(Icons.edit_outlined),
      onTap: saving ? null : () => editLine(row),
    );
  }

  Widget _results() {
    if (_matches.isEmpty) {
      return Center(child: Text(ar ? 'لا توجد نتائج' : 'No matching lines'));
    }
    final row = _matches[_cursor];
    return ListView.builder(
      key: ValueKey((needle, row)),
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _matches.length + 1,
      itemBuilder: (context, index) {
        if (index > 0) {
          final hit = _matches[(_cursor + index - 1) % _matches.length];
          return _line(hit, active: index == 1);
        }
        return Row(children: [
          IconButton(
            tooltip: ar ? 'النتيجة السابقة' : 'Previous match',
            onPressed: _matches.length > 1 ? () => _step(-1) : null,
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          Expanded(child: Semantics(
            liveRegion: true,
            child: Text(ar
                ? 'النتيجة ${_cursor + 1} من ${_matches.length}'
                : 'Match ${_cursor + 1} of ${_matches.length}',
                textAlign: TextAlign.center),
          )),
          IconButton(
            tooltip: ar ? 'النتيجة التالية' : 'Next match',
            onPressed: _matches.length > 1 ? () => _step(1) : null,
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
        ]);
      },
    );
  }

  Future<void> editLine(int row) async {
    final parts = draft.words(row);
    final start = draft.originalTime(row);
    var delta = draft.shift(row);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(builder: (ctx, update) {
        return AlertDialog(
          title: Text(ar ? 'تعديل السطر' : 'Edit line'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (start != null) ...[
              Text(ar ? 'بداية السطر' : 'Line start'),
              Semantics(liveRegion: true, child: Text(
                ImportedLyricsDraft.formatTime(start + delta),
                textDirection: TextDirection.ltr,
                style: Theme.of(ctx).textTheme.headlineSmall,
              )),
              Wrap(alignment: WrapAlignment.center, spacing: 6, children: [
                for (final step in const [-1000, -100, 100, 1000])
                  OutlinedButton(
                    onPressed: draft.canShift(row, delta + step)
                        ? () => update(() => delta += step) : null,
                    child: Text('${step > 0 ? '+' : ''}$step ms',
                        textDirection: TextDirection.ltr),
                  ),
                TextButton(
                  onPressed: delta == 0 ? null : () => update(() => delta = 0),
                  child: Text(ar ? 'التوقيت الأصلي' : 'Original timing'),
                ),
              ]),
              Text(ar ? 'تتحرك تكرارات السطر وتوقيت كلماته معاً.'
                  : 'Repeats and word timings move with this line.'),
            ] else if (draft.cue(row).isNotEmpty) Text(draft.cue(row)),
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
    if (mounted && accepted == true) {
      setState(() {
        draft.update(row, parts);
        if (start != null) draft.setShift(row, delta);
        _index.remove(row);
        if (needle.isNotEmpty) _find(needle, keepRow: row);
      });
    }
  }

  /// The editor only opens for an imported document. Export this draft,
  /// never provider text, translation output or a playback overlay.
  Future<void> exportDraft() async {
    if (saving) return;
    final arabic = ar;
    setState(() => saving = true);
    void message(String english, String localized) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(arabic ? localized : english)),
      );
    }

    try {
      final source = draft.render();
      final bytes = utf8.encode(source);
      if (bytes.length > ImportedLyrics.maxBytes) {
        message('Lyrics exceed the 512 KB import limit.', 'حجم الكلمات يتجاوز ٥١٢ كيلوبايت.');
        return;
      }
      // The import store keeps the document, not its original filename.
      final timed = AudioPlayerService.parseLyrics(source).any((l) => l.hasTimestamp);
      final ext = timed ? 'lrc' : 'txt';
      final title = String.fromCharCodes(widget.track.title.runes.take(42))
          .replaceAll(RegExp(r'[\x00-\x1f\\/:*?"<>|\u202a-\u202e\u2066-\u2069]'), '_')
          .trim();
      final file = title.isEmpty ? 'BeatBoss.$ext' : 'BeatBoss - $title.$ext';
      final pickerWrites = kIsWeb || PlatformHelper.isIOS || PlatformHelper.isAndroid;
      final path = await FilePicker.platform.saveFile(
        dialogTitle: arabic ? 'تصدير نسخة الكلمات' : 'Export lyrics copy',
        fileName: file,
        type: FileType.custom,
        allowedExtensions: [ext],
        bytes: pickerWrites ? bytes : null,
      );
      if (kIsWeb) return; // The browser manages the download and cancellation.
      if (path == null || path.isEmpty) return;
      if (!pickerWrites) {
        final target = path.toLowerCase().endsWith('.$ext') ? path : '$path.$ext';
        // Appending an extension can change the path confirmed by the picker.
        if (PlatformHelper.fileExists(target)) {
          message('Choose a new filename to keep the existing file.',
              'اختر اسماً جديداً للحفاظ على الملف الموجود.');
          return;
        }
        await PlatformHelper.writeBytesFile(target, bytes);
      }
      message('Exported ${ext.toUpperCase()} copy.',
          'تم تصدير نسخة ${ext.toUpperCase()}.');
    } catch (_) {
      message('Could not export lyrics.', 'تعذّر تصدير الكلمات.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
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
      canPop: !saving && !finding && !draft.changed,
      onPopInvokedWithResult: (popped, _) {
        if (popped || saving) return;
        if (finding) {
          _toggleFind();
        } else {
          discard();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: finding ? CloseButton(onPressed: _toggleFind) : null,
          title: finding
              ? TextField(
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: ar ? 'بحث في التعديلات' : 'Find in draft',
                  ),
                  onChanged: (text) => setState(() => _find(text)),
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                )
              : Text(ar ? 'تعديل الكلمات' : 'Edit lyrics'),
          actions: [
            if (!finding)
              IconButton(
                tooltip: ar ? 'بحث في التعديلات' : 'Find in draft',
                onPressed: saving ? null : _toggleFind,
                icon: const Icon(Icons.search),
              ),
            if (!finding)
              IconButton(
                tooltip: ar ? 'تصدير نسخة بالتعديلات الحالية' : 'Export copy with current edits',
                onPressed: saving ? null : exportDraft,
                icon: const Icon(Icons.file_download_outlined),
              ),
            TextButton(onPressed: draft.changed && !saving ? save : null,
                child: Text(ar ? 'حفظ' : 'Save')),
          ],
        ),
        body: SafeArea(child: needle.isNotEmpty ? _results() : ListView.builder(
          key: const PageStorageKey('imported-lyrics-edit'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: draft.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return ListTile(
                title: Text('${widget.track.title} · ${widget.track.artist}'),
                subtitle: Text(ar
                    ? 'عدّل النص وتوقيت السطور المتزامنة في نسخة التطبيق فقط. الملف الأصلي محفوظ.'
                    : 'Edit text and synced line timing in the app copy. Your original file stays intact.'),
              );
            }
            return _line(index - 1);
          },
        )),
      ),
    );
  }
}
