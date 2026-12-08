import 'package:blink/domain/rhythm_sample.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RhythmRun run(RhythmSample s, {int every = 20 * 60, int? rest = 120}) =>
      runSample(s, frequencySeconds: every, restSeconds: rest);

  test('every sample is about an hour', () {
    for (final s in RhythmSample.values) {
      expect(run(s).totalMinutes, inInclusiveRange(57, 60), reason: s.label);
    }
  });

  test('defaults: quick checks 1 break, mixed day 2, long scroll 2', () {
    expect(run(RhythmSample.quickChecks).breaks, hasLength(1));
    expect(run(RhythmSample.mixedDay).breaks, hasLength(2));
    expect(run(RhythmSample.longScroll).breaks, hasLength(2));
  });

  test('short locks only pause; a long enough one is a rest', () {
    final q = run(RhythmSample.quickChecks);
    expect(q.rests, 0);
    expect(q.shortLocks, 11);
    final m = run(RhythmSample.mixedDay);
    expect(m.rests, 1, reason: 'the 10-min coffee');
  });

  test('a shorter rest turns the quick checks into rests: no break', () {
    final q = run(RhythmSample.quickChecks, rest: 60);
    expect(q.rests, 11);
    expect(q.breaks, isEmpty);
  });

  test('never reset: the mixed day only pauses', () {
    final m = run(RhythmSample.mixedDay, rest: null);
    expect(m.rests, 0);
    expect(m.breaks, hasLength(2));
  });

  test('a longer interval means fewer breaks', () {
    expect(run(RhythmSample.longScroll, every: 30 * 60).breaks, hasLength(1));
    expect(run(RhythmSample.longScroll, every: 10 * 60).breaks, hasLength(4));
  });
}
