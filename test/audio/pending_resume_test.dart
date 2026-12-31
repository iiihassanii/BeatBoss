import 'package:beatboss/core/services/pending_resume.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const saved = Duration(minutes: 1, seconds: 20);
  const length = Duration(minutes: 4);
  late PendingResume resume;

  setUp(() {
    resume = PendingResume()..restore('A', saved, length);
  });

  test('T07 resumes A at 1:20 once, then starts from zero', () {
    resume.select('A', hasSource: false);
    expect(resume.duration, length);
    expect(resume.take('A'), saved);
    expect(resume.take('A'), isNull);
    expect(resume.duration, Duration.zero);
  });

  test('T07 choosing B before play discards the saved position of A', () {
    resume.select('B', hasSource: false);
    expect(resume.position, isNull);
    expect(resume.take('B'), isNull);
    expect(resume.take('A'), isNull);
  });

  test('T07 explicit queue replacement clears even a repeated track ID', () {
    resume.clear();
    resume.select('A', hasSource: false);
    expect(resume.take('A'), isNull);
    expect(resume.duration, Duration.zero);
  });

  test('T07 a different completed open cannot consume a newer restore', () {
    resume.restore('B', const Duration(seconds: 12), length);
    expect(resume.take('A'), isNull);
    expect(resume.take('B'), const Duration(seconds: 12));
  });

  test('T07 stale open cannot steal a same-ID seek from the new open', () async {
    final seeks = <Duration>[];
    Future<void> seek(Duration value) async => seeks.add(value);
    await resume.applyAfterOpen('A', () => false, seek);
    expect(seeks, isEmpty);
    expect(resume.position, saved);
    await resume.applyAfterOpen('A', () => true, seek);
    await resume.applyAfterOpen('A', () => true, seek);
    expect(seeks, [saved]);
  });

  test('T07 unseekable media cannot leak its offset into the next open', () async {
    await resume.applyAfterOpen('A', () => true, (_) async {
      throw UnsupportedError('unseekable fixture');
    });
    expect(resume.position, isNull);
    expect(resume.duration, Duration.zero);
  });

  test('T07 a live source never reapplies the session seek', () {
    resume.select('A', hasSource: true);
    expect(resume.take('A'), isNull);
  });
}
