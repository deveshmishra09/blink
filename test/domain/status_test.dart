import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/idle_state.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/desktop_hours.dart';

void main() {
  final now = DateTime(2026, 8, 24, 10);
  BreakState scheduled(Duration until) => BreakState(
    lastCompletedBreakTime: now.subtract(const Duration(minutes: 70)),
    breakTime: now.add(until),
  );

  test('next break line and compact text', () {
    final s = computeStatus(
      scheduled(const Duration(minutes: 25, seconds: 30)),
      Settings.defaults,
      now,
    );
    expect(s.lines, ['Next break in 25 minutes']);
    expect(s.headline, 'Next break in 25 minutes');
    expect(s.compactText, '25m left');
    expect(s.canStartBreakNow, isTrue);
  });

  test('time since last break mode', () {
    final s = computeStatus(
      scheduled(const Duration(minutes: 5)),
      Settings.defaults.copyWith(trayTextMode: TrayTextMode.timeSinceLastBreak),
      now,
    );
    expect(s.compactText, '1h10m since break');
  });

  test('timed disable', () {
    final s = computeStatus(
      BreakState(
        lastCompletedBreakTime: now,
        disableEndTime: now.add(const Duration(minutes: 80)),
      ),
      Settings.defaults.copyWith(breaksEnabled: false),
      now,
    );
    expect(s.lines, ['Disabled for 1h 20m']);
    expect(s.compactText, isNull);
  });

  test('outside working hours and disabled indefinitely', () {
    final evening = DateTime(2026, 8, 24, 20);
    final s = computeStatus(
      BreakState(lastCompletedBreakTime: evening),
      desktopHours.copyWith(breaksEnabled: false),
      evening,
    );
    expect(s.lines, ['Outside of working hours']);
    expect(s.headline, 'Outside of working hours');
  });

  test('break in progress hides the next break and Start break now', () {
    final s = computeStatus(
      BreakState(
        lastCompletedBreakTime: now,
        breakTime: now,
        havingBreak: true,
      ),
      Settings.defaults,
      now,
    );
    expect(s.headline, 'Break in progress');
    expect(s.canStartBreakNow, isFalse);
    expect(s.compactText, isNull);
  });

  test('A45 status is pure and reports Idle after a long lock', () {
    final state = BreakState(
      lastCompletedBreakTime: now,
      lockStart: now.subtract(const Duration(minutes: 6)),
    );
    final a = computeStatus(
      state,
      Settings.defaults,
      now,
      idle: IdleState.locked,
    );
    final b = computeStatus(
      state,
      Settings.defaults,
      now,
      idle: IdleState.locked,
    );
    expect(a, b);
    expect(a.lines, contains('Idle'));
    final fresh = BreakState(lastCompletedBreakTime: now);
    computeStatus(fresh, Settings.defaults, now, idle: IdleState.locked);
    expect(fresh.lockStart, isNull);
  });

  test('Home timings: next break, interval, disable end, resume time', () {
    final counting = computeStatus(
      scheduled(const Duration(minutes: 13)),
      Settings.defaults,
      now,
    );
    expect(counting.nextBreakAt, now.add(const Duration(minutes: 13)));
    expect(counting.breakFrequencySeconds, 20 * 60);
    expect(counting.outsideWorkingHours, isFalse);

    final end = now.add(const Duration(minutes: 39));
    final disabled = computeStatus(
      BreakState(lastCompletedBreakTime: now, disableEndTime: end),
      Settings.defaults.copyWith(breaksEnabled: false),
      now,
    );
    expect(disabled.nextBreakAt, isNull);
    expect(disabled.disabledUntil, end);

    // Monday 20:00, desktop default hours: back on Tuesday 09:00.
    final evening = DateTime(2026, 8, 24, 20);
    final outside = computeStatus(
      BreakState(lastCompletedBreakTime: evening),
      desktopHours,
      evening,
    );
    expect(outside.outsideWorkingHours, isTrue);
    expect(outside.resumesAt, DateTime(2026, 8, 25, 9));
    expect(Status.fromJson(outside.toJson()), outside);
  });
}
