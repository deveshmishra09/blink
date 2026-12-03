import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/idle_state.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine_harness.dart';

const _quick = Settings(
  workingHoursEnabled: false,
  breakFrequencySeconds: 60,
  idleResetLengthSeconds: 5,
  idleResetNotification: true,
);

void main() {
  group('A37 locked longer than one interval (branch 4b, E9)', () {
    test('unlocking right after the cycle restarts: plain reschedule', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 63), idle: IdleState.locked);
      // t+62: lock longer than F clears idleStart and lockStart (4b);
      // t+63: the first locked sample re-arms the schedule without a reset.
      expect(h.state.idleStart, isNull);
      expect(h.state.breakTime, isNotNull);
      h.run(const Duration(seconds: 1));
      expect(h.secondsSinceLastBreak, 64, reason: 'no idle reset');
      expect(h.all<ShowIdleNotification>(), isEmpty);
    });

    test('unlocking later in the cycle: idle reset with notice', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 70), idle: IdleState.locked);
      expect(h.state.breakTime, isNull);
      expect(h.state.idleStart, isNotNull);
      h.run(const Duration(seconds: 1));
      expect(h.secondsSinceLastBreak, 0);
      expect(h.all<ShowIdleNotification>(), hasLength(1));
    });
  });

  group('inputs that do not apply are ignored and logged', () {
    test('Start, End, Snooze and Skip without a matching phase', () {
      final h = EngineHarness(_quick)..init();
      h.apply(StartPressed(h.now));
      expect(h.last, [const LogLine('Start ignored [no strip]')]);
      h.apply(EndPressed(h.now));
      expect(h.last, [const LogLine('End ignored [no break in progress]')]);
      h.apply(SnoozePressed(h.now));
      expect(h.last, [const LogLine('Snooze ignored [not available]')]);
      h.apply(SkipPressed(h.now));
      expect(h.last, [const LogLine('Skip ignored [not available]')]);
      h.apply(OverlayClosed(h.now));
      expect(h.last, isEmpty);
    });

    test('OverlayClosed during a break ends it without sound', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak()
        ..apply(OverlayClosed(monday9am));
      expect(h.state.havingBreak, isFalse);
      expect(h.lastOf<PlaySound>(), isEmpty);
      expect(
        h.last,
        contains(const LogLine('Break overlay closed externally')),
      );
    });

    test('disabling indefinitely replaces a running timed disable', () {
      final h = EngineHarness(_quick)
        ..apply(DisableBreaks(monday9am, duration: const Duration(hours: 1)))
        ..apply(DisableBreaks(monday9am));
      expect(h.state.disableEndTime, isNull);
      h.run(const Duration(hours: 2));
      expect(h.settings.breaksEnabled, isFalse);
    });

    test('disable for an hour or more logs hours and minutes', () {
      final h = EngineHarness(
        _quick,
      )..apply(DisableBreaks(monday9am, duration: const Duration(minutes: 90)));
      expect(h.logs, contains('Disabled breaks for 1h30m'));
    });
  });

  group('value types', () {
    test('equality, hashing and helpers', () {
      const range = WorkingHoursRange(fromMinutes: 1, toMinutes: 2);
      expect(
        range.hashCode,
        const WorkingHoursRange(fromMinutes: 1, toMinutes: 2).hashCode,
      );
      expect(range.toString(), 'WorkingHoursRange(1-2)');
      const hours = WorkingHours(enabled: true, ranges: [range]);
      expect(hours.copyWith(enabled: false).enabled, isFalse);
      expect(hours.copyWith().ranges, [range]);
      expect(hours.hashCode, hours.copyWith().hashCode);
      expect(
        hours ==
            const WorkingHours(enabled: true, ranges: [defaultWorkingRange]),
        isFalse,
      );
      expect(Settings.defaults.hashCode, const Settings().hashCode);
      expect(SoundType.scifi.fileStem, 'scifi');
      expect(
        Settings.defaults.copyWith(trayTextEnabled: false).trayTextEnabled,
        isFalse,
      );

      final session = BreakSession(
        phase: BreakPhase.strip,
        phaseStartedAt: monday9am,
        startedFromTray: false,
        showSnooze: true,
        showSkip: false,
        timeSinceLastBreakSeconds: 3,
      );
      expect(BreakSession.fromJson(session.toJson()), session);
      expect(
        session.hashCode,
        BreakSession.fromJson(session.toJson()).hashCode,
      );
      expect(session.toString(), contains('strip'));
      final state = BreakState(
        lastCompletedBreakTime: monday9am,
        session: session,
      );
      expect(state.hashCode, BreakState.fromJson(state.toJson()).hashCode);
      expect(state.toString(), contains('BreakState'));

      expect(const HideOverlay(), const HideOverlay());
      expect(const HideOverlay().hashCode, const HideOverlay().hashCode);
      expect(const CloseOverlay().hashCode, const CloseOverlay().hashCode);
      const sound = PlaySound(SoundType.gong, SoundCue.end, 1);
      expect(
        sound.hashCode,
        const PlaySound(SoundType.gong, SoundCue.end, 1).hashCode,
      );
      expect(sound.toString(), 'PlaySound(GONG, end, 1.0)');
      expect(
        const ShowBreakNotification('a', 'b').hashCode,
        const ShowBreakNotification('a', 'b').hashCode,
      );
      expect(
        const ShowIdleNotification('a').hashCode,
        const ShowIdleNotification('a').hashCode,
      );
      expect(const LogLine('x').hashCode, const LogLine('x').hashCode);
      expect(const LogLine('x').toString(), 'LogLine(x)');
      expect(ShowStrip(session), ShowStrip(session));
      expect(ShowStrip(session).hashCode, ShowStrip(session).hashCode);
      expect(
        ShowBreak(session, fullScreen: true).hashCode,
        ShowBreak(session, fullScreen: true).hashCode,
      );

      final a = String.fromCharCode(97); // not a compile-time constant
      expect(
        ShowBreak(session, fullScreen: true) ==
            ShowBreak(session, fullScreen: true),
        isTrue,
      );
      expect(const CloseOverlay() == const HideOverlay(), isFalse);
      expect(ShowIdleNotification(a) == ShowIdleNotification(a), isTrue);

      final status = computeStatus(state, Settings.defaults, monday9am);
      expect(
        status.hashCode,
        computeStatus(state, Settings.defaults, monday9am).hashCode,
      );
      expect(status.toString(), contains('Status('));
    });
  });
}
