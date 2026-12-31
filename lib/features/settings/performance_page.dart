import 'dart:collection';
import 'dart:developer' show Timeline;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/material.dart';

/// Local, opt-in diagnostics. No media, request or cache keys are collected.
class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key});

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage>
    with WidgetsBindingObserver {
  static const _capacity = 300;
  final _samples = ListQueue<({int build, int raster})>(_capacity);
  bool _visible = false;
  bool _recording = false;
  int _startedAt = 0;
  late _CacheSnapshot _cache;

  @override
  void initState() {
    super.initState();
    _cache = _CacheSnapshot.read();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    final active = TickerMode.of(context);
    _visible = current && active;
    if (!_visible) _stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _recording) {
      setState(_stop);
    }
  }

  void _start() {
    final binding = WidgetsBinding.instance;
    if (!_visible || _recording ||
        binding.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _samples.clear();
    _cache = _CacheSnapshot.read();
    _startedAt = Timeline.now;
    _recording = true;
    binding.addTimingsCallback(_collect);
  }

  void _stop() {
    if (!_recording) return;
    _recording = false;
    WidgetsBinding.instance.removeTimingsCallback(_collect);
    _cache = _CacheSnapshot.read();
  }

  void _collect(List<FrameTiming> frames) {
    if (!_recording) return;
    // Flutter can deliver a batch containing frames from a previous route.
    for (final frame in frames) {
      if (frame.timestampInMicroseconds(FramePhase.vsyncStart) < _startedAt) {
        continue;
      }
      if (_samples.length == _capacity) _samples.removeFirst();
      _samples.add((
        build: frame.buildDuration.inMicroseconds,
        raster: frame.rasterDuration.inMicroseconds,
      ));
    }
    // Refresh on demand. Rebuilding here would keep generating idle frames.
  }

  @override
  void dispose() {
    _stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    final unit = ar ? 'مللي ثانية' : 'ms';
    final ui = _samples.map((s) => s.build).toList()..sort();
    final raster = _samples.map((s) => s.raster).toList()..sort();
    String percentile(List<int> sorted, int p) {
      if (sorted.isEmpty) return '—';
      final index = (sorted.length * p / 100).ceil() - 1;
      return '${(sorted[index] / 1000).toStringAsFixed(2)} $unit';
    }

    Widget metric(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: Text(label)),
            const SizedBox(width: 12),
            Flexible(
              flex: 2,
              child: Text(value, textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall),
            ),
          ],
        ),
      ),
    );

    Widget section(String label, List<Widget> rows) => Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(label, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: 6),
            ...rows,
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'مراقب الأداء' : 'Performance monitor'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(ar
                ? 'يقيس آخر ٣٠٠ إطار من هذه الشاشة فقط. يتوقف القياس عند مغادرتها، وتُحذف النتائج عند إغلاقها.'
                : 'Measure the last 300 frames on this screen only. Sampling stops when you leave. Closing this page discards the results.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => setState(_recording ? _stop : _start),
                  icon: Icon(_recording ? Icons.stop : Icons.play_arrow),
                  label: Text(_recording
                      ? (ar ? 'إيقاف القياس' : 'Stop sampling')
                      : (ar ? 'قياس جديد' : 'New sample')),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _cache = _CacheSnapshot.read();
                  }),
                  icon: const Icon(Icons.refresh),
                  label: Text(ar ? 'تحديث النتائج' : 'Refresh results'),
                ),
              ],
            ),
            if (_recording)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(ar
                      ? 'القياس جارٍ. مرّر الصفحة، ثم حدّث النتائج بعد لحظة لعرض الإطارات المستلمة.'
                      : 'Sampling. Scroll this page, then refresh after a moment to see reported frames.'),
                ),
              ),
            section(ar ? 'زمن الإطار' : 'Frame timings', [
              metric(ar ? 'عدد الإطارات' : 'Frames received', '${ui.length}'),
              metric(ar ? 'بناء الواجهة · الوسيط' : 'Build · median',
                  percentile(ui, 50)),
              metric(ar ? 'بناء الواجهة · المئين ٩٥' : 'Build · p95',
                  percentile(ui, 95)),
              metric(ar ? 'الرسم · الوسيط' : 'Raster · median',
                  percentile(raster, 50)),
              metric(ar ? 'الرسم · المئين ٩٥' : 'Raster · p95',
                  percentile(raster, 95)),
              Text(ar
                  ? 'المئين ٩٥ هو الزمن الذي لم تتجاوزه ٩٥٪ من العينات.'
                  : '95% of samples took no longer than the p95 value.',
                  style: theme.textTheme.bodySmall),
            ]),
            section(ar ? 'ذاكرة صور Flutter' : 'Flutter image cache', [
              metric(ar ? 'الصور المحفوظة' : 'Cached images',
                  '${_cache.count} / ${_cache.limit}'),
              metric(ar ? 'المستخدم والحد الأقصى' : 'Used / limit',
                  '${_cache.usedMiB} / ${_cache.limitMiB} MiB'),
              metric(ar ? 'الصور النشطة' : 'Live images', '${_cache.live}'),
              metric(ar ? 'قيد التحميل' : 'Pending images', '${_cache.pending}'),
              Text(ar
                  ? 'هذه الأرقام تخص ذاكرة الصور فقط، وقد تتداخل الفئات.'
                  : 'Only image cache usage is shown. Counts may overlap.',
                  style: theme.textTheme.bodySmall),
            ]),
          ],
        ),
      ),
    );
  }
}

class _CacheSnapshot {
  _CacheSnapshot._(ImageCache cache)
      : count = cache.currentSize,
        limit = cache.maximumSize,
        usedMiB = (cache.currentSizeBytes / 1048576).toStringAsFixed(1),
        limitMiB = (cache.maximumSizeBytes / 1048576).toStringAsFixed(1),
        live = cache.liveImageCount,
        pending = cache.pendingImageCount;

  factory _CacheSnapshot.read() => _CacheSnapshot._(PaintingBinding.instance.imageCache);

  final int count;
  final int limit;
  final String usedMiB;
  final String limitMiB;
  final int live;
  final int pending;
}
