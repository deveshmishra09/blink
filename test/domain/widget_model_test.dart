// The home-screen widgets' model: what each state shows. The Android side
// (WidgetRenderer.kt) only lays this out; checked on devices per
// docs/testing.md.
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/domain/widget_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tuesday 8 December 2026, 10:00.
  final now = DateTime(2026, 12, 8, 10);
  const s = Settings.defaults; // every day 09:00–21:00, every 20 min, 20 s

  Status status({
    bool enabled = true,
    bool breaking = false,
    DateTime? next,
    DateTime? until,
    bool outside = false,
    DateTime? resumes,
  }) => Status(
    lines: const [],
    headline: '',
    compactText: null,
    breaksEnabled: enabled,
    havingBreak: breaking,
    canStartBreakNow: enabled && !breaking,
    nextBreakAt: next,
    breakFrequencySeconds: 1200,
    disabledUntil: until,
    outsideWorkingHours: outside,
    resumesAt: resumes,
  );

  test('counting: minutes rounded up, arc fills toward the break', () {
    final m = widgetModelOf(
      status(next: now.add(const Duration(minutes: 11, seconds: 30))),
      s,
      now,
    );
    expect(m.mode, WidgetMode.counting);
    expect(m.minutes, 12);
    expect(m.fraction, closeTo(1 - 690 / 1200, 1e-9));
    expect(m.nextAt, '10:11');
    expect(m.headline, 'Next break in 12 min');
    expect(m.rhythm, 'Every 20 min · 20 s');
    expect(m.dayTitle, 'Breaks until 21:00');
    expect(m.daySub, 'Working hours · Tuesday');
    expect(m.enabled, isTrue);
  });

  test('paused for a time says when it comes back', () {
    final m = widgetModelOf(
      status(enabled: false, until: DateTime(2026, 12, 8, 15, 30)),
      s,
      now,
    );
    expect(m.mode, WidgetMode.paused);
    expect(m.backAt, '15:30');
    expect(m.headline, 'Paused until 15:30');
    expect(m.enabled, isFalse);
    expect(m.minutes, isNull);
  });

  test('paused until enabled has no time', () {
    final m = widgetModelOf(status(enabled: false), s, now);
    expect(m.headline, 'Breaks paused');
    expect(m.daySub, 'Until you turn them on');
  });

  test('rest of day is Off today, back at the next working start', () {
    final m = widgetModelOf(
      status(enabled: false, until: DateTime(2026, 12, 8, 23, 59, 59)),
      s,
      now,
    );
    expect(m.mode, WidgetMode.offToday);
    expect(m.dayTitle, 'Off today');
    expect(m.daySub, 'Back at 09:00 Wed');
  });

  test('Off today with working hours off comes back tomorrow', () {
    final m = widgetModelOf(
      status(enabled: false, until: DateTime(2026, 12, 8, 23, 59, 59)),
      s.copyWith(workingHoursEnabled: false),
      now,
    );
    expect(m.daySub, 'Back tomorrow');
    expect(m.backAt, 'Tomorrow');
  });

  test('outside working hours says when they begin', () {
    final m = widgetModelOf(
      status(outside: true, resumes: DateTime(2026, 12, 9, 9)),
      s,
      DateTime(2026, 12, 8, 22),
    );
    expect(m.mode, WidgetMode.outside);
    expect(m.headline, 'Back at 09:00 Wed');
  });

  test('a break in progress', () {
    final m = widgetModelOf(status(breaking: true), s, now);
    expect(m.mode, WidgetMode.breaking);
    expect(m.headline, 'Break in progress');
    expect(m.canStart, isFalse);
  });

  test('carries the Highlight colour and theme', () {
    final m = widgetModelOf(
      status(),
      s.copyWith(highlightColor: HighlightColor.teal, appTheme: AppTheme.dark),
      now,
    );
    expect(m.accent, HighlightColor.teal.argb);
    expect(m.onAccent, HighlightColor.teal.onArgb);
    expect(m.toJson()['theme'], 'DARK');
  });

  test('equal models compare equal, so unchanged ones are not resent', () {
    final a = widgetModelOf(status(), s, now);
    final b = widgetModelOf(status(), s, now);
    expect(a, b);
  });
}
