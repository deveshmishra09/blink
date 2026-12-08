// Engine parity scenarios: PRD Chapter 9 section A. Test names carry the
// parity IDs; expectations come from BreakTimer breaks.ts (Study Chapter 4).
import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/idle_state.dart';
import 'package:blink/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/desktop_hours.dart';
import 'engine_harness.dart';

const _f = 60; // frequency used by the short scenarios
const _quick = Settings(
  workingHoursEnabled: false,
  breakFrequencySeconds: _f,
  breakLengthSeconds: 2 * 60,
  soundType: SoundType.blip,
  breakSoundVolume: 1,
  idleResetLengthSeconds: 5,
  immediatelyStartBreaks: false,
);

void main() {
  group('scheduling', () {
    test('A01 init with breaks enabled schedules one frequency ahead', () {
      final h = EngineHarness()..init();
      expect(h.secondsToNextBreak, 28 * 60);
      expect(
        h.logs.single,
        'Scheduling next break [isPostpone=false] [seconds=1680] '
        '[postponeLength=180] [frequency=1680] [scheduledFor=09:28:00]',
      );
    });

    test('A02 init with breaks disabled schedules nothing', () {
      final h = EngineHarness(anyTime.copyWith(breaksEnabled: false))..init();
      expect(h.state.breakTime, isNull);
    });

    test('A07 a frequency of 0 still fires (treated as 1 s by the gap)', () {
      final h = EngineHarness(_quick.copyWith(breakFrequencySeconds: 0))
        ..init()
        ..run(const Duration(seconds: 2));
      expect(h.state.havingBreak, isTrue);
    });

    test('A50 time since last break keeps counting while disabled', () {
      final h = EngineHarness(anyTime.copyWith(breaksEnabled: false))
        ..init()
        ..run(const Duration(minutes: 3));
      expect(h.secondsSinceLastBreak, 180);
    });
  });

  group('firing', () {
    test('A03 popup break shows the strip without tracking', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      expect(h.lastOf<ShowStrip>(), hasLength(1));
      expect(h.state.session!.phase, BreakPhase.strip);
      expect(h.state.currentBreakStartTime, isNull);
      expect(h.logs, contains('Break started [type=POPUP]'));
    });

    test('A04 immediate start skips the strip and plays the start sound', () {
      final h = EngineHarness(_quick.copyWith(immediatelyStartBreaks: true))
        ..init()
        ..runUntilBreak();
      final show = h.lastOf<ShowBreak>().single;
      expect(show.fullScreen, isTrue);
      expect(show.session.endTime, h.now.add(const Duration(seconds: 120)));
      expect(h.state.currentBreakStartTime, h.now);
      expect(
        h.lastOf<PlaySound>().single,
        const PlaySound(SoundType.blip, SoundCue.start, 1),
      );
    });

    test('A05 notification break is instantaneous', () {
      final h = EngineHarness(
        _quick.copyWith(
          notificationType: NotificationType.notification,
          breakMessage: 'Rest<br>your eyes <b>now</b>',
        ),
      )..init();
      h.run(const Duration(seconds: _f + 1));
      expect(
        h.all<ShowBreakNotification>().single,
        const ShowBreakNotification('Time for a break!', 'Rest your eyes now'),
      );
      expect(h.all<PlaySound>().single.cue, SoundCue.start);
      expect(h.state.havingBreak, isFalse);
      expect(h.logs, contains('Break completed [type=notification]'));
      expect(h.secondsToNextBreak, _f);
    });

    test('A06 sound NONE plays nothing', () {
      final h = EngineHarness(
        _quick.copyWith(
          soundType: SoundType.none,
          immediatelyStartBreaks: true,
          breakLengthSeconds: 5,
        ),
      )..init();
      h.run(const Duration(seconds: _f + 10));
      expect(h.all<PlaySound>(), isEmpty);
    });

    test('A21 start break now ignores enabled and working hours', () {
      final h = EngineHarness(
        const Settings(breaksEnabled: false),
        DateTime(2026, 8, 23, 22), // Sunday night
      )..apply(StartBreakNow(DateTime(2026, 8, 23, 22)));
      expect(h.state.startedFromTray, isTrue);
      expect(h.lastOf<ShowBreak>(), hasLength(1));
      expect(h.state.session!.startedFromTray, isTrue);
    });

    test('A22 start break now during a break is ignored', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      h.apply(StartBreakNow(h.now));
      expect(h.last, [const LogLine('Start break now ignored [having break]')]);
    });
  });

  group('strip', () {
    test('A14 grace and countdown then automatic start at 120 s', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      final stripAt = h.now;
      h.run(const Duration(seconds: 119));
      expect(h.state.session!.phase, BreakPhase.strip);
      h.run(const Duration(seconds: 1));
      final session = h.state.session!;
      expect(session.phase, BreakPhase.breaking);
      expect(session.phaseStartedAt, stripAt.add(const Duration(seconds: 120)));
      expect(h.state.currentBreakStartTime, session.phaseStartedAt);
    });

    test('A15 Start sets one end time and restarts tracking', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      h.jump(const Duration(seconds: 10));
      h.apply(StartPressed(h.now));
      expect(h.state.session!.endTime, h.now.add(const Duration(seconds: 120)));
      expect(h.state.currentBreakStartTime, h.now);
    });

    test('A12 Snooze schedules the postpone length, closes, no sound', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      h.apply(SnoozePressed(h.now));
      expect(h.secondsToNextBreak, 180);
      expect(h.state.postponedCount, 1);
      expect(h.state.havingBreak, isFalse);
      expect(h.lastOf<CloseOverlay>(), hasLength(1));
      expect(h.lastOf<PlaySound>(), isEmpty);
      expect(h.logs, contains('Break snoozed [count=1]'));
    });

    test('A12 Skip schedules the full frequency and counts', () {
      final h = EngineHarness(_quick.copyWith(skipBreakEnabled: true))
        ..init()
        ..runUntilBreak();
      h.apply(SkipPressed(h.now));
      expect(h.secondsToNextBreak, _f);
      expect(h.state.postponedCount, 1);
    });

    test('A10 snooze limit hides Snooze on the third strip', () {
      final h = EngineHarness(
        _quick.copyWith(postponeLimit: 2, postponeLengthSeconds: 10),
      )..init();
      for (var i = 0; i < 2; i++) {
        h.runUntilBreak();
        expect(h.state.session!.showSnooze, isTrue);
        h.apply(SnoozePressed(h.now));
      }
      h.runUntilBreak();
      expect(h.state.session!.showSnooze, isFalse);
      h.apply(SnoozePressed(h.now));
      expect(h.state.havingBreak, isTrue, reason: 'snooze is not available');
    });

    test('A09 limit 0 allows unlimited snoozes', () {
      final h = EngineHarness(_quick.copyWith(postponeLengthSeconds: 10))
        ..init();
      for (var i = 0; i < 8; i++) {
        h.runUntilBreak();
        expect(h.state.session!.showSnooze, isTrue);
        h.apply(SnoozePressed(h.now));
      }
    });

    test('A11 skip consumes snooze allowance (E5)', () {
      final h = EngineHarness(
        _quick.copyWith(postponeLimit: 1, skipBreakEnabled: true),
      )..init();
      h
        ..runUntilBreak()
        ..apply(SkipPressed(h.now))
        ..runUntilBreak();
      expect(h.state.session!.showSnooze, isFalse);
    });

    test('A13 immediate start disables Snooze and Skip', () {
      final h = EngineHarness(
        _quick.copyWith(immediatelyStartBreaks: true, skipBreakEnabled: true),
      )..init();
      h.runUntilBreak();
      expect(h.state.session!.showSnooze, isFalse);
      expect(h.state.session!.showSkip, isFalse);
    });

    test('A08 snooze with a 0 s postpone length reschedules at frequency', () {
      // The engine applies the window close in the same step, so endPopupBreak
      // finds the snoozed time not in the future and schedules a full interval
      // (the deterministic form of the desktop race, E2).
      final h = EngineHarness(_quick.copyWith(postponeLengthSeconds: 0))
        ..init()
        ..runUntilBreak();
      h.apply(SnoozePressed(h.now));
      expect(h.secondsToNextBreak, _f);
      expect(h.state.postponedCount, 0);
    });
  });

  group('break end', () {
    EngineHarness inBreak({Settings settings = _quick}) {
      final h = EngineHarness(settings)
        ..init()
        ..runUntilBreak();
      h.apply(StartPressed(h.now));
      return h;
    }

    test('A16 natural end completes, plays the end sound, reschedules', () {
      final h = inBreak()..run(const Duration(seconds: 120));
      expect(h.state.havingBreak, isFalse);
      expect(h.lastOf<CloseOverlay>(), hasLength(1));
      expect(
        h.lastOf<PlaySound>().single,
        const PlaySound(SoundType.blip, SoundCue.end, 1),
      );
      expect(h.secondsSinceLastBreak, 0);
      expect(
        h.logs,
        contains('Break completed [duration=120s] [required=120s]'),
      );
      expect(h.secondsToNextBreak, _f);
      expect(h.state.postponedCount, 0);
    });

    test('A17 ending at 40 percent is too short', () {
      final h = inBreak()..run(const Duration(seconds: 48));
      final before = h.state.lastCompletedBreakTime;
      h.apply(EndPressed(h.now));
      expect(h.state.lastCompletedBreakTime, before);
      expect(
        h.logs,
        contains('Break too short [duration=48s] [required=120s]'),
      );
      expect(h.secondsToNextBreak, _f);
    });

    test('A18 ending at 50 percent completes', () {
      final h = inBreak()..run(const Duration(seconds: 60));
      h.apply(EndPressed(h.now));
      expect(h.secondsSinceLastBreak, 0);
    });

    test('A19 the end is applied once', () {
      final h = inBreak()..apply(EndPressed(monday9am));
      final after = h.state;
      h.apply(OverlayClosed(h.now));
      expect(h.state, after);
      expect(h.last, isEmpty);
    });

    test('A20 settings saved during a break keep the future break time', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak()
        ..apply(SnoozePressed(monday9am)); // count 1
      h.runUntilBreak();
      h.apply(SaveSettings(h.now, h.settings.copyWith(textColor: '#000000')));
      expect(h.state.havingBreak, isTrue);
      h.apply(StartPressed(h.now));
      h.run(const Duration(seconds: 30));
      h.apply(EndPressed(h.now)); // before the rescheduled time (save + 60 s)
      expect(h.state.postponedCount, 1, reason: 'future breakTime was kept');
    });

    test('A23 disabling during a break closes it', () {
      final h = inBreak()..apply(DisableBreaks(monday9am));
      expect(h.state.havingBreak, isFalse);
      expect(h.lastOf<CloseOverlay>(), hasLength(1));
      expect(h.settings.breaksEnabled, isFalse);
      h.tick();
      expect(h.state.breakTime, isNull);
    });

    test('break without backdrop uses the centred window', () {
      final h = inBreak(settings: _quick.copyWith(showBackdrop: false));
      expect(h.lastOf<ShowBreak>().single.fullScreen, isFalse);
    });
  });

  // Screen-time counting: R = 5 s rest, F = 60 s frequency.
  group('screen time: away pauses, a rest restarts', () {
    test('A31 screen off longer than the rest restarts the count', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 10));
      h
        ..jump(const Duration(minutes: 2))
        ..tick();
      expect(h.secondsSinceLastBreak, 0);
      expect(h.secondsToNextBreak, _f);
      expect(h.all<ShowIdleNotification>(), isEmpty);
      expect(h.logs, contains('Break auto-detected via idle reset'));
    });

    test('A32 the lit lock screen pauses the count like screen off', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 10))
        ..run(const Duration(seconds: 20), idle: IdleState.locked);
      expect(h.secondsToNextBreak, 50, reason: 'paused while locked');
      expect(h.state.havingBreak, isFalse);
      h.run(const Duration(seconds: 1));
      expect(h.secondsToNextBreak, _f, reason: '20 s away is a rest');
    });

    test('A33 an away gap of at least the rest resets with notice', () {
      final h = EngineHarness(_quick.copyWith(idleResetNotification: true))
        ..init()
        ..run(const Duration(seconds: 10));
      h
        ..jump(const Duration(seconds: 30))
        ..tick();
      expect(h.all<ShowIdleNotification>().single.body, 'Away for 00:00:30');
      expect(h.secondsSinceLastBreak, 0);
      expect(h.secondsToNextBreak, _f);
      expect(h.logs, contains('Break auto-detected via idle reset'));
    });

    test('A34 Never reset: time away only pauses, without notice', () {
      final h =
          EngineHarness(
              _quick.copyWith(
                idleResetEnabled: false,
                idleResetNotification: true,
              ),
            )
            ..init()
            ..run(const Duration(seconds: 10));
      h
        ..jump(const Duration(hours: 8))
        ..tick();
      expect(h.all<ShowIdleNotification>(), isEmpty);
      expect(h.secondsToNextBreak, 50);
      expect(h.secondsSinceLastBreak, 10, reason: 'screen time only');
    });

    test('A35 an absence shorter than the rest pauses the count', () {
      final h = EngineHarness(_quick.copyWith(idleResetLengthSeconds: 60))
        ..init()
        ..run(const Duration(seconds: 20));
      h
        ..jump(const Duration(seconds: 30))
        ..tick();
      expect(h.secondsToNextBreak, 40);
      expect(h.secondsSinceLastBreak, 20);
    });

    test('A36 a break due at the unlock waits 30 s', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 50));
      h
        ..jump(const Duration(seconds: 4))
        ..tick();
      expect(h.secondsToNextBreak, 30);
      expect(h.logs.last, startsWith('Break waits after unlock'));
      h.run(const Duration(seconds: 29));
      expect(h.state.havingBreak, isFalse);
      h.run(const Duration(seconds: 2));
      expect(h.state.havingBreak, isTrue);
    });

    test('idle input (not sent on Android) counts as use', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 3), idle: IdleState.idle);
      expect(h.secondsToNextBreak, 57);
      expect(h.state.idleStart, isNull);
    });

    test('A38 a break is never shown on the lock screen', () {
      final h = EngineHarness(_quick.copyWith(idleResetLengthSeconds: 30))
        ..init()
        ..run(const Duration(seconds: 55))
        ..run(const Duration(seconds: 15), idle: IdleState.locked);
      expect(h.state.havingBreak, isFalse);
      expect(h.secondsToNextBreak, 5);
      h.run(const Duration(seconds: 1));
      expect(h.state.havingBreak, isFalse);
      expect(h.secondsToNextBreak, 30, reason: 'unlock wait');
    });

    test('A39 a backward clock change larger than the rest resets', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 5));
      h
        ..now = h.now.subtract(const Duration(hours: 1))
        ..tick();
      expect(h.logs, contains('Break auto-detected via idle reset'));
      expect(h.secondsToNextBreak, _f);
    });
  });

  group('working hours', () {
    final officeHours = desktopHours.copyWith(
      breakFrequencySeconds: _f,
      breakLengthSeconds: 2 * 60,
      soundType: SoundType.blip,
      breakSoundVolume: 1,
      immediatelyStartBreaks: false,
    );

    test('A25 leaving working hours drops the break', () {
      final h = EngineHarness(officeHours, DateTime(2026, 8, 24, 18, 0, 50))
        ..init()
        ..run(const Duration(seconds: 15));
      expect(h.state.breakTime, isNull);
    });

    test('A26 entering working hours resets and schedules a full interval', () {
      final h = EngineHarness(officeHours, DateTime(2026, 8, 24, 8, 59, 50))
        ..init()
        ..run(const Duration(seconds: 15));
      expect(h.logs, contains('Reset time since last break [working-hours]'));
      expect(h.state.breakTime, isNotNull);
      expect(h.secondsSinceLastBreak, lessThan(10));
    });
  });

  group('settings, enable and disable', () {
    test('A40 enabling resets time since last break and schedules', () {
      final h = EngineHarness(_quick.copyWith(breaksEnabled: false))
        ..init()
        ..run(const Duration(seconds: 30));
      h.apply(SaveSettings(h.now, h.settings.copyWith(breaksEnabled: true)));
      expect(h.secondsSinceLastBreak, 0);
      expect(h.secondsToNextBreak, _f);
      expect(h.logs, contains('Reset time since last break [enable]'));
    });

    test('A41 saving any setting restarts the countdown', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 40));
      h.apply(SaveSettings(h.now, h.settings.copyWith(textColor: '#000000')));
      expect(h.secondsToNextBreak, _f);
      expect(h.lastOf<PersistSettings>(), hasLength(1));
    });

    test('autoLaunch change is applied to the platform', () {
      final h = EngineHarness(_quick)
        ..apply(SaveSettings(monday9am, _quick.copyWith(autoLaunch: false)));
      expect(h.lastOf<SetAutoLaunch>().single.enabled, isFalse);
    });

    test('A42 a timed disable re-enables on the first tick after expiry', () {
      final h = EngineHarness(_quick)
        ..init()
        ..apply(
          DisableBreaks(monday9am, duration: const Duration(minutes: 30)),
        );
      expect(h.settings.breaksEnabled, isFalse);
      expect(
        h.state.disableEndTime,
        monday9am.add(const Duration(minutes: 30)),
      );
      h
        ..jump(const Duration(minutes: 30))
        ..tick();
      expect(h.settings.breaksEnabled, isTrue);
      expect(h.state.disableEndTime, isNull);
      expect(h.state.breakTime, isNotNull);
    });

    test('A43 rest of day ends at 23:59:59 local', () {
      final at = DateTime(2026, 8, 24, 15);
      final h = EngineHarness(_quick, at)..apply(DisableRestOfDay(at));
      expect(h.state.disableEndTime, DateTime(2026, 8, 24, 23, 59, 59));
    });

    test('A44 a stale timed disable does not re-enable breaks (fix E18)', () {
      final h = EngineHarness(_quick)
        ..init()
        ..apply(DisableBreaks(monday9am, duration: const Duration(hours: 1)));
      h.apply(SaveSettings(h.now, h.settings.copyWith(breaksEnabled: true)));
      h.apply(SaveSettings(h.now, h.settings.copyWith(breaksEnabled: false)));
      h
        ..jump(const Duration(hours: 1, seconds: 1))
        ..tick();
      expect(h.settings.breaksEnabled, isFalse);
    });

    test('enable clears a pending timed disable', () {
      final h = EngineHarness(_quick)
        ..apply(DisableBreaks(monday9am, duration: const Duration(hours: 1)))
        ..apply(EnableBreaks(monday9am));
      expect(h.state.disableEndTime, isNull);
      expect(h.settings.breaksEnabled, isTrue);
    });
  });

  group('calls (FR-ENG-22 to FR-ENG-26)', () {
    test('E15 a break due during a call waits for the call to end', () {
      final h = EngineHarness(_quick)
        ..init()
        ..run(const Duration(seconds: 70), inCall: true);
      expect(h.state.havingBreak, isFalse);
      expect(h.state.postponedCount, 0);
      h.run(const Duration(seconds: 1));
      expect(h.state.havingBreak, isTrue);
    });

    test('E16 a call during the strip hides it and offers it fresh after', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak()
        ..run(const Duration(seconds: 100));
      h.run(const Duration(seconds: 60), inCall: true);
      expect(h.state.session!.hidden, isTrue);
      expect(h.all<HideOverlay>(), hasLength(1));
      h.run(const Duration(seconds: 1));
      expect(h.state.session!.phase, BreakPhase.strip);
      expect(h.state.session!.phaseStartedAt, h.now);
      expect(h.lastOf<ShowStrip>(), hasLength(1));
      expect(h.state.postponedCount, 0);
    });

    test('E17 a call during the break pauses and resumes it', () {
      final h = EngineHarness(_quick)
        ..init()
        ..runUntilBreak();
      h.apply(StartPressed(h.now));
      final originalEnd = h.state.session!.endTime!;
      h.run(const Duration(seconds: 30));
      h.run(const Duration(seconds: 40), inCall: true);
      expect(h.all<PlaySound>().where((s) => s.cue == SoundCue.end), isEmpty);
      h.run(const Duration(seconds: 1));
      expect(
        h.state.session!.endTime,
        originalEnd.add(const Duration(seconds: 40)),
      );
      h.run(const Duration(seconds: 89));
      expect(h.state.havingBreak, isFalse);
      expect(
        h.logs,
        contains('Break completed [duration=120s] [required=120s]'),
      );
    });
  });

  group('screen off during a break (FR-ENG-11a)', () {
    test(
      'a strip that expired with the screen off starts and ends silently',
      () {
        final h = EngineHarness(_quick.copyWith(idleResetLengthSeconds: 600))
          ..init()
          ..runUntilBreak();
        h
          ..jump(const Duration(seconds: 59)) // screen off, no ticks; under F
          ..tick();
        expect(h.state.session!.phase, BreakPhase.strip);
        h
          ..jump(const Duration(seconds: 59))
          ..tick()
          ..jump(const Duration(seconds: 59))
          ..tick()
          ..jump(const Duration(seconds: 59))
          ..tick()
          ..jump(const Duration(seconds: 59))
          ..tick();
        expect(h.state.havingBreak, isFalse);
        expect(h.all<PlaySound>(), isEmpty);
      },
    );
  });

  test('state round-trips through JSON', () {
    final h = EngineHarness(_quick)
      ..init()
      ..runUntilBreak();
    expect(BreakState.fromJson(h.state.toJson()), h.state);
  });
}
