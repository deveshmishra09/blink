# Chapter 5
## BREAK ENGINE SPECIFICATION

This chapter specifies `lib/domain` and `lib/application/engine_driver.dart`. It is a port of Study Chapter 4; where this chapter is silent, the Study governs.

### 5.1 Settings Schema

**FR-SET-1** (must) `Settings` has exactly the desktop fields, names, units, enum string values and defaults, plus the single Android-only field `playSoundsWhenSilenced` (user decision, 2026-12-03). Validation is applied on every load and every save (fix E22, E23); an invalid field is replaced by its default and the replacement is logged.

**TABLE 5.1 — Settings Fields, Defaults and Validation**

| Field | Type | Default | Valid range (port) |
|-------|------|---------|--------------------|
| `autoLaunch` | bool | true | — |
| `breaksEnabled` | bool | true | — |
| `trayTextEnabled` | bool | true | — |
| `trayTextMode` | enum | `TIME_TO_NEXT_BREAK` | `TIME_TO_NEXT_BREAK`, `TIME_SINCE_LAST_BREAK` |
| `notificationType` | enum | `POPUP` | `POPUP`, `NOTIFICATION` |
| `breakFrequencySeconds` | int | 1680 | 0 to 86399 (0 behaves as 1, E1) |
| `breakLengthSeconds` | int | 120 | 0 to 86399 |
| `postponeLengthSeconds` | int | 180 | 0 to 86399 |
| `postponeLimit` | int | 0 | 0 to 5 (0 = no limit) |
| `workingHoursEnabled` | bool | true | — |
| `workingHoursMonday` .. `Friday` | `WorkingHours` | enabled, `[{540, 1080}]` | at least one range; `0 <= fromMinutes < toMinutes <= 1439` (fix E27) |
| `workingHoursSaturday`, `Sunday` | `WorkingHours` | disabled, `[{540, 1080}]` | same |
| `idleResetEnabled` | bool | true | — |
| `idleResetLengthSeconds` | int | 300 | 0 to 86399 (0 behaves as 1) |
| `idleResetNotification` | bool | false | — |
| `soundType` | enum | `GONG` | `NONE`, `GONG`, `BLIP`, `BLOOP`, `PING`, `SCIFI` |
| `playSoundsWhenSilenced` | bool | false | Android-only addition (FR-SND-2); ignored by desktop, kept on import and export |
| `breakSoundVolume` | double | 1.0 | 0.0 to 1.0 |
| `breakTitle` | string | "Time for a break." | any; max 200 characters |
| `breakMessage` | string | "Rest your eyes.\nStretch your legs.\nBreathe. Relax." | any; max 2000 characters |
| `backgroundColor` | string | `#16a085` | `#rrggbb` |
| `textColor` | string | `#ffffff` | `#rrggbb` |
| `showBackdrop` | bool | true | — |
| `backdropOpacity` | double | 0.7 | 0.2 to 1.0 |
| `endBreakEnabled` | bool | true | — |
| `skipBreakEnabled` | bool | false | — |
| `postponeBreakEnabled` | bool | true | — |
| `immediatelyStartBreaks` | bool | false | — |

**FR-SET-2** (must) `settings.json` layout: `{ "schemaVersion": 2, "settings": {...}, "appInitialized": false, "disableEndTime": null }`, mirroring Study Table 5.3 (`settingsVersion` is renamed `schemaVersion` only in the file envelope; the import accepts either).

**FR-SET-9** (should) Import: a desktop `config.json` (or its `settings` object) can be imported from the About screen; it runs through migrations and validation. Export writes the same envelope. (Helps users who run BreakTimer on desktop; no sync.)

### 5.2 Engine Shape

**FR-ENG-1** (must) The engine is a pure function:

```dart
EngineResult reduce(BreakState state, Settings settings, EngineInput input);
// EngineResult = (BreakState next, List<Effect> effects)
```

`EngineInput` is one of: `Tick(now, idleState)`, `InitBreaks(now)`, `SettingsSaved(previous, next, now)`, `StartBreakNow(now)`, `StripAction(snooze | skip | start, now)`, `StripCountdownOver(now)`, `BreakEndReached(now)`, `EndBreakPressed(now)`, `OverlayClosed(now)`, `Enable(now)`, `Disable(duration?, now)`, `DisableUntilEndOfDay(now)`, `DisableTimerCheck(now)`. Time and idle state are inputs, never read inside `domain/`. This makes every desktop scenario (Study Chapter 4, Study Table 8.1) a plain unit test.

**FR-ENG-2** (must) `Effect` is one of: `ShowStrip(BreakSession)`, `ShowBreak(BreakSession)`, `ResizeOverlay(fullScreen | centred)`, `CloseOverlay`, `PlaySound(type, start | end, volume)`, `ShowBreakNotification(title, body)`, `ShowIdleNotification(awayText)`, `UpdateStatus(Status)`, `PersistSettings`, `PersistRuntime`, `SetAutoLaunch(bool)`, `Log(context)`.

**FR-ENG-3** (must) `EngineDriver` serialises inputs through one queue, calls `reduce`, persists, then performs effects in order. Effects never call back into the engine synchronously.

### 5.3 State

**FR-ENG-4** (must) `BreakState` contains every field of Study Table 4.1 with identical meaning, plus `session` (the current `BreakSession`, or null) and `disableEndTime`. `lastCompletedBreakTime` initialises to the engine start time on a fresh start (Chapter 4.3).

**FR-ENG-5** (must) Status rendering (`Status` for the notification, tile and home screen) is computed by a pure function of `(state, settings, now, idleState)` and has no side effect (fix E15).

### 5.4 Tick

**FR-ENG-6** (must) `Tick(now, idleState)` implements Study 4.4 steps 1 to 7 in order, including the `finally` update of `lastTick`, the `|now - lastTick|` gap (absolute value, so backward clock changes larger than F also reset), the three reconciliation branches 4a, 4b, 4c with first-match-wins, and the early returns of steps 5 and 6. The `checkIdle` side effect on `lockStart` is reproduced exactly (Study 4.2), including that the first locked sample returns false.

**FR-ENG-7** (must) `scheduleNextBreak(isPostpone)` implements Study 4.3, including the idle reset consumed through `idleStart`, `postponedCount = 0` on idle reset, and use of the raw postpone length (E2).

**FR-ENG-8** (must) Working hours: `inWorkingHoursAt(now, settings)` implements Study 4.2 exactly: inclusive both ends at minute resolution, `DateTime.weekday` mapped so that Sunday uses `workingHoursSunday`, local time zone.

**FR-ENG-9** (must) Entering working hours resets `lastCompletedBreakTime` (step 1); leaving drops `breakTime` (step 5); returning schedules a full interval (step 6) (E4, E30).

### 5.5 Firing and the Popup Flow

**FR-ENG-10** (must) `doBreak` implements Study 4.6. Notification type: `ShowBreakNotification("Time for a break!", stripHtml(breakMessage))`, `PlaySound(start)` unless `NONE`, mark completed, schedule the next break, all within one input. Popup type: emit `ShowStrip` or, if `immediatelyStartBreaks || startedFromTray`, `ShowBreak` with `endTime = now + breakLengthSeconds` and start tracking (fix D5: the engine always issues the end time).

**FR-ENG-11** (must) Strip phases are driven by the engine from `session.phaseStartedAt`: grace for 60 s, countdown until 120 s, then `StripCountdownOver` (scheduled by the driver as a one-shot timer while the screen is on; evaluated on the next tick otherwise). The overlay only displays.

**FR-ENG-11a** (must) Phase transitions are computed from timestamps, never from elapsed ticks, so a screen-off period during a break gives the desktop outcome: if the strip's 120 s passed while the screen was off, the break is taken to have started at `phaseStartedAt + 120 s` with `endTime` from that instant; if that end time has also passed, the break ends on the next tick. A break that ends while the screen is off ends without the end sound (there is nobody to hear a cue meant for the person at the screen); this is the only audio deviation and is listed in Chapter 9. As on desktop, a lock or screen-off period never cancels a break that is already on screen (steps 5 to 7 are skipped while `havingBreak`).

**FR-ENG-12** (must) Snooze and Skip implement Study 4.7: both increment `postponedCount` (E5); Snooze schedules `postponeLengthSeconds`, Skip schedules the full frequency; both emit `CloseOverlay`; neither plays a sound. Availability uses `getAllowPostpone()` and the `immediatelyStartBreaks` rules exactly.

**FR-ENG-13** (must) Start (button or countdown over): start tracking (restart `currentBreakStartTime`), set `endTime = now + breakLengthSeconds`, emit `ShowBreak` and `ResizeOverlay(showBackdrop ? fullScreen : centred)`, emit `PlaySound(start)` once.

**FR-ENG-14** (must, fix E8) A break never becomes visible while `idleState` is `locked` or the screen is off. If it falls due in that state, `doBreak` is deferred: `breakTime` stays as it is, and the break fires on the first tick with `active` (normally `USER_PRESENT`). If the lock lasts longer than R, the normal away rules then apply and the break is dropped as on desktop.

**FR-ENG-15** (must) End: `BreakEndReached` (end time passed) and `EndBreakPressed` both emit `PlaySound(end)` and `CloseOverlay`, then apply `endPopupBreak` (Study 4.8) exactly once per break (E13): completion if tracked duration is at least `breakLengthSeconds / 2` seconds, flags cleared, and if `breakTime` is not in the future, `postponedCount = 0` and a full interval is scheduled. Button label: "Cancel Break" while elapsed fraction < 0.5, else "End Break".

**FR-ENG-16** (must) `StartBreakNow` implements Study 4.6: `startedFromTray = true`, `breakTime = now`, `doBreak`, bypassing enabled, working-hours and idle checks (E12). It is unavailable while `havingBreak`.

**FR-ENG-17** (must) If the overlay cannot be shown (permission revoked), the popup break falls back to a heads-up notification on channel `breaks` with actions **Start**, **Snooze** (if allowed) and **Skip** (if allowed). Start opens a full-screen break activity (`BreakActivity`, `showWhenLocked` false) rendered by the overlay engine. The fallback is logged on every occurrence and the Settings screen shows a persistent banner (Chapter 6.2).

### 5.5a Calls in Progress (recommended; awaiting user confirmation, Chapter 10 Q4)

Desktop has no analogue. A break overlay covering the in-call screen could stop the user from hanging up, so calls are handled explicitly.

**FR-ENG-22** (must) The platform reports `inCall` = `AudioManager.getMode()` is `MODE_RINGTONE`, `MODE_IN_CALL` or `MODE_IN_COMMUNICATION`. This needs no permission and covers both telephone and VoIP calls. Changes come from `AudioManager.OnModeChangedListener` on API 31 and later, and from a check on every tick and every screen-on below API 31.

**FR-ENG-23** (must) While `inCall`, a break never starts: a due break is deferred exactly like FR-ENG-14 and fires on the first tick after the call ends. Deferral does not change `postponedCount`.

**FR-ENG-24** (must) If a call starts while the strip is showing, the strip is removed without counting a snooze or skip, and a fresh strip (timers restarted) is shown on the first tick after the call ends.

**FR-ENG-25** (must) If a call starts during the break phase, the overlay is hidden at once and the break is paused: on call end, `endTime` is pushed back by the call's duration and the break card is shown again with the remaining time. Completion tracking excludes the paused time. No sound plays during a call.

**FR-ENG-26** (must) A call long enough for the proximity sensor to turn the screen off follows the normal screen-off rules (Chapter 4.4), so a call longer than `idleResetLengthSeconds` with the screen off counts as a natural break, as walking away from the keyboard does on desktop.

### 5.6 Settings, Enable and Disable

**FR-ENG-18** (must) `SettingsSaved` implements Study 4.9: apply `SetAutoLaunch` if changed, persist, reset `lastCompletedBreakTime` when breaks go from off to on, then `initBreaks` (restart countdown, E10). A save during a break keeps the break on screen and leaves a future `breakTime` (E11).

**FR-ENG-19** (must) Disable and Enable implement Study 3.6: durations 30 min, 1 h, 2 h, 4 h, rest of day (until 23:59:59 local, E20) and indefinitely; disabling during a break closes the overlay. `disableEndTime` persists across restarts (E17). Expiry is checked on every tick (instead of every 5 s; E19).

**FR-ENG-20** (must, fix E18) Any change of `breaksEnabled` made through Settings or Enable clears `disableEndTime`; only timed disables set it.

### 5.7 Formatting

**TABLE 5.2 — Formatting Functions (port verbatim unless marked)**

| Function | Output |
|----------|--------|
| `compactDuration(s)` | "<1m" if s < 60; "Xm"; "Xh"; "XhYm" (Study 6.8) |
| `nextBreakLabel(minutes)` | "Next break in N minutes", "Next break in 1 minute", "Next break in less than a minute" (truncated minutes) |
| `disableRemaining(ms)` | "<1m", "Xm", "Xh Ym" |
| `sinceLastBreak(s)` | "Xh Ym since last break", "Xh since last break", "Xm since last break", "Less than 1m since last break" |
| `awayText(s)` | "Away for HH:MM:SS" with standard carry at 60 (fix D4) |
| `remaining(ms)` | "MM:SS" using total minutes (fix D1) |
| `stripHtml(text)` | `<br>` and `<br/>` to a space, other tags removed, trimmed |

### 5.8 Logging

**FR-ENG-21** (must) Every decision logs the desktop context string (Study 3.9 and Table 4.4), for example "Break auto-detected via idle reset", "Scheduling next break [isPostpone=..] [seconds=..] ...". The scenario tests assert on these strings, which makes the desktop log a parity oracle.

### 5.9 Migrations

**FR-SET-10** (must) The migration chain of Study Table 5.4 is ported as pure functions (`migrations.dart`) with the same detection rules, so imported desktop files from any version upgrade correctly. A failing migration stops the chain, keeps the last good version and logs the error (E24). New installs write `schemaVersion: 2`. Future schema changes add version 3 and later.
