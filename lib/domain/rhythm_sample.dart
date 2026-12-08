/// The one-hour samples onboarding uses to show where breaks would land
/// with the user's choices. Pure: the same screen-time rules as the engine
/// (time away pauses the count; away for the rest length restarts it),
/// without its clock.
library;

/// One stretch of a sample hour: the phone in use, or locked.
typedef SampleSpan = ({bool use, double minutes});

/// The three sample hours, each 58 to 60 minutes long.
enum RhythmSample {
  quickChecks('Quick checks', 'Checks', [
    (use: true, minutes: 3), (use: false, minutes: 1.8), //
    (use: true, minutes: 4), (use: false, minutes: 1.5),
    (use: true, minutes: 3), (use: false, minutes: 1.8),
    (use: true, minutes: 2), (use: false, minutes: 1.6),
    (use: true, minutes: 4), (use: false, minutes: 1.8),
    (use: true, minutes: 3), (use: false, minutes: 1.5),
    (use: true, minutes: 3), (use: false, minutes: 1.8),
    (use: true, minutes: 4), (use: false, minutes: 1.6),
    (use: true, minutes: 3), (use: false, minutes: 1.8),
    (use: true, minutes: 4), (use: false, minutes: 1.5),
    (use: true, minutes: 3), (use: false, minutes: 1.8),
    (use: true, minutes: 3.5),
  ]),
  mixedDay('Mixed day', 'Mixed', [
    (use: true, minutes: 13), (use: false, minutes: 1.5), //
    (use: true, minutes: 5), (use: false, minutes: 1.8),
    (use: true, minutes: 4), (use: false, minutes: 10),
    (use: true, minutes: 17), (use: false, minutes: 1),
    (use: true, minutes: 6.7),
  ]),
  longScroll('Long scroll', 'Scroll', [
    (use: true, minutes: 48), (use: false, minutes: 12), //
  ]);

  const RhythmSample(this.label, this.short, this.spans);

  final String label;

  /// For the segmented control.
  final String short;
  final List<SampleSpan> spans;
}

/// A sample hour run through the user's rhythm.
final class RhythmRun {
  RhythmRun._(this.spans, this.points, this.breaks, this.useMinutes);

  /// The spans with their start, and whether a lock counted as a rest.
  final List<({SampleSpan span, double start, bool rest})> spans;

  /// The countdown towards the next break (minutes of use) over time.
  final List<({double minute, double count})> points;

  /// When breaks land, in minutes from the start.
  final List<double> breaks;

  final double useMinutes;

  double get totalMinutes =>
      spans.isEmpty ? 0 : spans.last.start + spans.last.span.minutes;

  int get shortLocks => spans.where((s) => !s.span.use && !s.rest).length;

  int get rests => spans.where((s) => s.rest).length;
}

/// Runs [sample] with a break every [frequencySeconds] of use and a rest
/// after [restSeconds] away (null: never reset, time away only pauses).
RhythmRun runSample(
  RhythmSample sample, {
  required int frequencySeconds,
  required int? restSeconds,
}) {
  const step = 1 / 30; // two seconds
  final every = frequencySeconds / 60;
  final rest = restSeconds == null ? null : restSeconds / 60;
  var t = 0.0, count = 0.0, use = 0.0;
  final spans = <({SampleSpan span, double start, bool rest})>[];
  final points = <({double minute, double count})>[(minute: 0, count: 0)];
  final breaks = <double>[];
  for (final s in sample.spans) {
    final isRest = !s.use && rest != null && s.minutes >= rest;
    spans.add((span: s, start: t, rest: isRest));
    if (!s.use) {
      t += s.minutes;
      points.add((minute: t, count: count));
      if (isRest) {
        count = 0;
        points.add((minute: t, count: 0));
      }
      continue;
    }
    final end = t + s.minutes;
    while (t < end - 1e-9) {
      t += step;
      count += step;
      use += step;
      if (count >= every - 1e-9) {
        points.add((minute: t, count: every));
        breaks.add(t);
        count = 0;
      }
      points.add((minute: t, count: count));
    }
  }
  return RhythmRun._(spans, points, breaks, use);
}
