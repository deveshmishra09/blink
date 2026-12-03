/// The break scheduler: a pure port of BreakTimer `app/main/lib/breaks.ts`
/// plus the renderer-driven popup flow (Study Chapter 4, PRD Chapter 5).
///
/// [reduce] is a pure function. Internally it copies the state into a
/// mutable `_Machine` whose methods mirror the desktop functions one to one,
/// so the code can be checked against `breaks.ts` line by line.
library;

import 'break_state.dart';
import 'engine_io.dart';
import 'formatting.dart';
import 'idle_state.dart';
import 'settings.dart';
import 'working_hours.dart';

/// `getAllowPostpone`: a limit of 0 means unlimited.
bool allowPostpone(Settings settings, int postponedCount) =>
    settings.postponeLimit == 0 || postponedCount < settings.postponeLimit;

/// Applies one [input] and returns the next state, settings and effects.
EngineResult reduce(BreakState state, Settings settings, EngineInput input) {
  final m = _Machine(state, settings, input.now);
  switch (input) {
    case Tick(:final idle, :final inCall):
      m.tick(idle, inCall);
    case InitBreaks():
      m.initBreaks();
    case SaveSettings(:final settings):
      m.setSettings(settings);
    case StartBreakNow():
      m.startBreakNow();
    case SnoozePressed():
      m.postponeFromStrip(skip: false);
    case SkipPressed():
      m.postponeFromStrip(skip: true);
    case StartPressed():
      m.startPressed();
    case EndPressed():
      m.endPressed();
    case OverlayClosed():
      m.overlayClosed();
    case EnableBreaks():
      m.setBreaksEnabled(true);
    case DisableBreaks(:final duration):
      m.disable(duration);
    case DisableRestOfDay(:final now):
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
      m.disable(endOfDay.difference(now));
  }
  return m.result();
}

/// A late start or end (screen was off) by more than this plays no sound
/// (PRD FR-ENG-11a).
const Duration _soundLateness = Duration(seconds: 2);

final class _Machine {
  _Machine(BreakState s, this.settings, this.now)
    : breakTime = s.breakTime,
      havingBreak = s.havingBreak,
      postponedCount = s.postponedCount,
      idleStart = s.idleStart,
      lockStart = s.lockStart,
      lastTick = s.lastTick,
      startedFromTray = s.startedFromTray,
      lastCompletedBreakTime = s.lastCompletedBreakTime,
      currentBreakStartTime = s.currentBreakStartTime,
      session = s.session,
      disableEndTime = s.disableEndTime;

  Settings settings;
  final DateTime now;
  final List<Effect> effects = [];

  DateTime? breakTime;
  bool havingBreak;
  int postponedCount;
  DateTime? idleStart;
  DateTime? lockStart;
  DateTime? lastTick;
  bool startedFromTray;
  DateTime lastCompletedBreakTime;
  DateTime? currentBreakStartTime;
  BreakSession? session;
  DateTime? disableEndTime;

  EngineResult result() => (
    state: BreakState(
      lastCompletedBreakTime: lastCompletedBreakTime,
      breakTime: breakTime,
      havingBreak: havingBreak,
      postponedCount: postponedCount,
      idleStart: idleStart,
      lockStart: lockStart,
      lastTick: lastTick,
      startedFromTray: startedFromTray,
      currentBreakStartTime: currentBreakStartTime,
      session: session,
      disableEndTime: disableEndTime,
    ),
    settings: settings,
    effects: List.unmodifiable(effects),
  );

  void log(String message) => effects.add(LogLine(message));

  // ---- Settings-derived values ------------------------------------------

  /// `getSecondsFromSettings`: a value of 0 is treated as 1 second (E1).
  int _atLeastOne(int seconds) => seconds == 0 ? 1 : seconds;
  int get idleResetSeconds => _atLeastOne(settings.idleResetLengthSeconds);
  int get breakSeconds => _atLeastOne(settings.breakFrequencySeconds);

  double _secondsBetween(DateTime a, DateTime b) =>
      a.difference(b).inMilliseconds.abs() / 1000;

  // ---- Time since last break --------------------------------------------

  void resetTimeSinceLastBreak(String context) {
    lastCompletedBreakTime = now;
    log(context);
  }

  void markBreakCompleted(String context) {
    resetTimeSinceLastBreak(context);
    currentBreakStartTime = null;
  }

  void startBreakTracking([DateTime? at]) {
    currentBreakStartTime = at ?? now;
  }

  /// Completed if at least half the configured length elapsed (Study 4.8).
  void completeBreakTracking(Duration duration) {
    if (currentBreakStartTime == null) return;
    final length = settings.breakLengthSeconds;
    final seconds = (duration.inMilliseconds / 1000).round();
    if (duration.inMilliseconds >= length * 1000 / 2) {
      markBreakCompleted(
        'Break completed [duration=${seconds}s] [required=${length}s]',
      );
    } else {
      log('Break too short [duration=${seconds}s] [required=${length}s]');
    }
    currentBreakStartTime = null;
  }

  // ---- Scheduling --------------------------------------------------------

  void createIdleNotification() {
    final start = idleStart;
    if (!settings.idleResetEnabled || start == null) return;
    if (settings.idleResetNotification) {
      final seconds = (now.difference(start).inMilliseconds / 1000).round();
      effects.add(ShowIdleNotification(awayText(seconds)));
    }
  }

  void scheduleNextBreak({bool isPostpone = false}) {
    if (idleStart != null) {
      createIdleNotification();
      idleStart = null;
      postponedCount = 0;
      resetTimeSinceLastBreak('Break auto-detected via idle reset');
    }
    // The raw settings are used here, as on desktop (E2).
    final seconds = isPostpone
        ? settings.postponeLengthSeconds
        : settings.breakFrequencySeconds;
    final next = now.add(Duration(seconds: seconds));
    breakTime = next;
    log(
      'Scheduling next break [isPostpone=$isPostpone] [seconds=$seconds] '
      '[postponeLength=${settings.postponeLengthSeconds}] '
      '[frequency=${settings.breakFrequencySeconds}] '
      '[scheduledFor=${clockTime(next)}]',
    );
  }

  void initBreaks() {
    if (settings.breaksEnabled) scheduleNextBreak();
  }

  /// `setSettings` in store.ts (Study 4.9) with fix E18.
  void setSettings(Settings next) {
    final previous = settings;
    if (previous.autoLaunch != next.autoLaunch) {
      effects.add(SetAutoLaunch(next.autoLaunch));
    }
    settings = next;
    effects.add(PersistSettings(next));
    if (!previous.breaksEnabled && next.breaksEnabled) {
      resetTimeSinceLastBreak('Reset time since last break [enable]');
    }
    // Fix E18: only a timed disable may leave an end time behind.
    if (previous.breaksEnabled != next.breaksEnabled) disableEndTime = null;
    initBreaks();
  }

  // ---- Breaks -------------------------------------------------------------

  void endPopupBreak() {
    final started = currentBreakStartTime;
    if (started != null) completeBreakTracking(now.difference(started));
    log('Break ended');
    final existing = breakTime;
    havingBreak = false;
    startedFromTray = false;
    session = null;
    if (existing == null || !existing.isAfter(now)) {
      postponedCount = 0;
      breakTime = null;
      scheduleNextBreak();
    }
  }

  BreakSession _newSession(BreakPhase phase) => BreakSession(
    phase: phase,
    phaseStartedAt: now,
    startedFromTray: startedFromTray,
    showSnooze:
        settings.postponeBreakEnabled &&
        allowPostpone(settings, postponedCount) &&
        !settings.immediatelyStartBreaks,
    showSkip: settings.skipBreakEnabled && !settings.immediatelyStartBreaks,
    timeSinceLastBreakSeconds:
        now.difference(lastCompletedBreakTime).inMilliseconds ~/ 1000,
  );

  void _playStart() {
    if (settings.soundType != SoundType.none) {
      effects.add(
        PlaySound(
          settings.soundType,
          SoundCue.start,
          settings.breakSoundVolume,
        ),
      );
    }
  }

  void _playEnd() {
    if (settings.soundType != SoundType.none) {
      effects.add(
        PlaySound(settings.soundType, SoundCue.end, settings.breakSoundVolume),
      );
    }
  }

  /// Enter the break phase at [at] (`BREAK_START`: one shared end time, D5).
  void startBreakPhase(DateTime at) {
    startBreakTracking(at);
    final end = at.add(Duration(seconds: settings.breakLengthSeconds));
    final current = session ?? _newSession(BreakPhase.breaking);
    final next = current.copyWith(
      phase: BreakPhase.breaking,
      phaseStartedAt: at,
      endTime: end,
    );
    session = next;
    log('Break phase started [endTime=${clockTime(end)}]');
    effects.add(ShowBreak(next, fullScreen: settings.showBackdrop));
    if (now.difference(at) <= _soundLateness) _playStart();
  }

  void doBreak() {
    havingBreak = true;
    log('Break started [type=${settings.notificationType.wire}]');

    final isNotification =
        settings.notificationType == NotificationType.notification;
    final immediate = settings.immediatelyStartBreaks || startedFromTray;
    if (isNotification || immediate) startBreakTracking();

    if (isNotification) {
      effects.add(
        ShowBreakNotification(
          'Time for a break!',
          stripHtml(settings.breakMessage),
        ),
      );
      _playStart();
      markBreakCompleted('Break completed [type=notification]');
      havingBreak = false;
      // Desktop never clears this flag in notification mode, so a later
      // popup break would skip its strip; cleared here.
      startedFromTray = false;
      scheduleNextBreak();
      return;
    }

    if (immediate) {
      session = _newSession(BreakPhase.breaking);
      startBreakPhase(now);
    } else {
      final strip = _newSession(BreakPhase.strip);
      session = strip;
      effects.add(ShowStrip(strip));
    }
  }

  void startBreakNow() {
    if (havingBreak) {
      log('Start break now ignored [having break]');
      return;
    }
    log('Start break now selected');
    startedFromTray = true;
    breakTime = now;
    doBreak();
  }

  /// `postponeBreak` followed by the window-close `endPopupBreak`.
  void postponeFromStrip({required bool skip}) {
    final s = session;
    final allowed = skip ? s?.showSkip : s?.showSnooze;
    if (!havingBreak ||
        s == null ||
        s.phase != BreakPhase.strip ||
        allowed != true) {
      log('${skip ? 'Skip' : 'Snooze'} ignored [not available]');
      return;
    }
    postponedCount++;
    havingBreak = false;
    log('Break ${skip ? 'skipped' : 'snoozed'} [count=$postponedCount]');
    if (skip) {
      log('Creating break with normal frequency');
      scheduleNextBreak();
    } else {
      log('Creating break with postpone length');
      scheduleNextBreak(isPostpone: true);
    }
    effects.add(const CloseOverlay());
    endPopupBreak();
  }

  void startPressed() {
    final s = session;
    if (!havingBreak || s == null || s.phase != BreakPhase.strip || s.hidden) {
      log('Start ignored [no strip]');
      return;
    }
    startBreakPhase(now);
  }

  void endPressed() {
    final s = session;
    if (!havingBreak || s == null || s.phase != BreakPhase.breaking) {
      log('End ignored [no break in progress]');
      return;
    }
    _playEnd();
    effects.add(const CloseOverlay());
    endPopupBreak();
  }

  void overlayClosed() {
    if (!havingBreak) return;
    log('Break overlay closed externally');
    endPopupBreak();
  }

  void _naturalEnd(DateTime end) {
    final started = currentBreakStartTime;
    if (started != null) completeBreakTracking(end.difference(started));
    if (now.difference(end) <= _soundLateness) _playEnd();
    effects.add(const CloseOverlay());
    endPopupBreak();
  }

  // ---- Enable and disable (tray.ts) -------------------------------------

  void setBreaksEnabled(bool enabled) {
    if (enabled) {
      log('Enabled breaks');
      disableEndTime = null;
    } else if (havingBreak) {
      effects.add(const CloseOverlay());
      endPopupBreak();
    }
    setSettings(settings.copyWith(breaksEnabled: enabled));
  }

  void disable(Duration? duration) {
    if (duration == null) {
      log('Disabled breaks indefinitely');
      setBreaksEnabled(false);
      // Shortcuts can send this while a timed disable runs (the desktop tray
      // hides Disable then); indefinitely means no timer.
      disableEndTime = null;
      return;
    }
    final minutes = duration.inMinutes;
    log(
      minutes >= 60
          ? 'Disabled breaks for ${minutes ~/ 60}h${minutes % 60}m'
          : 'Disabled breaks for ${minutes}m',
    );
    setBreaksEnabled(false);
    disableEndTime = now.add(duration);
  }

  void checkDisableTimeout() {
    final end = disableEndTime;
    if (end != null && !now.isBefore(end)) {
      disableEndTime = null;
      setSettings(settings.copyWith(breaksEnabled: true));
    }
  }

  // ---- Tick ----------------------------------------------------------------

  /// `checkIdle`, including its side effect on [lockStart] (Study 4.2).
  bool checkIdle(IdleState state) {
    if (state == IdleState.locked) {
      final start = lockStart;
      if (start == null) {
        lockStart = now;
        return false;
      }
      return _secondsBetween(now, start).round() > idleResetSeconds;
    }
    lockStart = null;
    if (!settings.idleResetEnabled) return false;
    return state == IdleState.idle;
  }

  bool checkShouldHaveBreak(IdleState idle) {
    final inHours = inWorkingHoursAt(now, settings);
    final isIdle = checkIdle(idle);
    return !havingBreak && settings.breaksEnabled && inHours && !isIdle;
  }

  void tick(IdleState idle, bool inCall) {
    checkDisableTimeout();
    try {
      _desktopTick(idle, inCall);
      _advanceSession(inCall);
    } finally {
      lastTick = now;
    }
  }

  /// `tick()` in breaks.ts, steps 1 to 7 (Study 4.4).
  void _desktopTick(IdleState idle, bool inCall) {
    final previous = lastTick;
    final inHours = inWorkingHoursAt(now, settings);
    final wasInHours = previous != null
        ? inWorkingHoursAt(previous, settings)
        : inHours;
    if (!wasInHours && inHours) {
      resetTimeSinceLastBreak('Reset time since last break [working-hours]');
    }

    final shouldHaveBreak = checkShouldHaveBreak(idle);

    final gap = previous != null ? _secondsBetween(now, previous) : 0.0;
    final lock = lockStart;
    final lockSeconds = lock != null ? _secondsBetween(now, lock) : null;

    if (gap > breakSeconds) {
      lockStart = null;
      breakTime = null;
      resetTimeSinceLastBreak('Break auto-detected via system suspension');
    } else if (lock != null && lockSeconds! > breakSeconds) {
      idleStart = null;
      lockStart = null;
    } else if (gap > idleResetSeconds) {
      if (idleStart == null) {
        lockStart = null;
        idleStart = previous;
      }
      scheduleNextBreak();
    }

    if (!shouldHaveBreak && !havingBreak && breakTime != null) {
      if (checkIdle(idle)) {
        idleStart = now.subtract(Duration(seconds: idleResetSeconds));
      }
      breakTime = null;
      return;
    }

    if (shouldHaveBreak && breakTime == null) {
      scheduleNextBreak();
      return;
    }

    final due = breakTime;
    if (shouldHaveBreak && due != null && now.isAfter(due)) {
      // Fix E8 and FR-ENG-23: never show a break on a locked device or
      // during a call; it fires on the first tick after.
      final visible = idle == IdleState.active || idle == IdleState.unknown;
      if (visible && !inCall) doBreak();
    }
  }

  /// The renderer's timers (strip phases, break end) and call handling.
  void _advanceSession(bool inCall) {
    final s = session;
    if (!havingBreak || s == null) return;

    if (inCall) {
      if (!s.hidden) {
        if (s.phase == BreakPhase.strip) {
          session = s.copyWith(hidden: true);
          log('Break prompt hidden [call]');
        } else {
          session = s.copyWith(hidden: true, pausedAt: now);
          log('Break paused [call]');
        }
        effects.add(const HideOverlay());
      }
      return;
    }

    if (s.hidden) {
      if (s.phase == BreakPhase.strip) {
        final strip = s.copyWith(hidden: false, phaseStartedAt: now);
        session = strip;
        log('Break prompt shown again [call ended]');
        effects.add(ShowStrip(strip));
      } else {
        final pause = now.difference(s.pausedAt ?? now);
        final resumed = s.copyWith(
          hidden: false,
          endTime: s.endTime!.add(pause),
          clearPausedAt: true,
        );
        session = resumed;
        // Paused time does not count towards completion (FR-ENG-25).
        currentBreakStartTime = currentBreakStartTime?.add(pause);
        log('Break resumed [call ended] [paused=${pause.inSeconds}s]');
        effects.add(ShowBreak(resumed, fullScreen: settings.showBackdrop));
      }
      return;
    }

    if (s.phase == BreakPhase.strip) {
      final autoStart = s.phaseStartedAt.add(BreakSession.stripTotal);
      if (now.isBefore(autoStart)) return;
      startBreakPhase(autoStart);
    }

    final current = session!;
    final end = current.endTime;
    if (current.phase == BreakPhase.breaking &&
        end != null &&
        !now.isBefore(end)) {
      _naturalEnd(end);
    }
  }
}
