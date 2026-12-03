# Chapter 4
## THE BREAK SCHEDULER STATE MACHINE

This chapter is normative. The Android break engine (PRD Chapter 5) must reproduce it, apart from the defects in Chapter 7 that the PRD explicitly corrects. Source: `app/main/lib/breaks.ts`, with `windows.ts`, `ipc.ts` and the break renderer components for the popup flow. Diagrams: `diagram-timer-state-machine.mmd` (abstract states) and `diagram-tick-decision-flow.mmd` (the exact tick algorithm).

### 4.1 State Variables

All scheduler state is module-level and **in memory only**.

**TABLE 4.1 — Scheduler State**

| Variable | Type | Initial | Meaning |
|----------|------|---------|---------|
| `breakTime` | moment or null | null | When the next break is due; null means no break is scheduled |
| `havingBreak` | boolean | false | A break (strip or break window) is on screen |
| `postponedCount` | number | 0 | Snoozes **and skips** since the last completed cycle |
| `idleStart` | Date or null | null | Start of the current away period, consumed by `scheduleNextBreak` |
| `lockStart` | Date or null | null | When the screen was first seen locked |
| `lastTick` | Date or null | null | Wall-clock time of the previous tick |
| `startedFromTray` | boolean | false | Current break was started with "Start break now" |
| `lastCompletedBreakTime` | Date | time of module load | Basis for "time since last break" |
| `currentBreakStartTime` | Date or null | null | Start of break-time tracking for the 50 percent rule |
| `powerMonitor` | object | Electron's | Injected through `initBreaks(monitor?)` for tests |

### 4.2 Derived Inputs

- `getSecondsFromSettings(s) = s || 1`. Break frequency and idle reset length are never zero: zero becomes one second.
- `checkInWorkingHoursAt(now, settings)`: true if `workingHoursEnabled` is false; otherwise false if today's day is disabled; otherwise true if any range has `fromMinutes <= minuteOfDay <= toMinutes`. Both ends are inclusive at minute resolution, so a 09:00 to 18:00 range includes 18:00:00 to 18:00:59. The day is `now.day()` (0 is Sunday) mapped to the seven `workingHours<Day>` keys. Ranges cannot cross midnight.
- `checkIdle()` (has a side effect on `lockStart`):
  1. `state = powerMonitor.getSystemIdleState(idleResetSeconds)`, which returns `active`, `idle` (no input for at least that many seconds), `locked` or `unknown`.
  2. If `locked`: when `lockStart` is null, set it to now and return **false**; otherwise return `lockSeconds > idleResetSeconds`. This branch runs **even when Smart Breaks is off**.
  3. Otherwise clear `lockStart`; return false if `idleResetEnabled` is off; else return `state === "idle"`.
- `shouldHaveBreak = !havingBreak && breaksEnabled && inWorkingHours && !checkIdle()`.

### 4.3 `scheduleNextBreak(isPostpone = false)`

1. If `idleStart` is set (an away period just ended): show the idle notification (only when `idleResetEnabled` and `idleResetNotification`), clear `idleStart`, set `postponedCount = 0`, and reset `lastCompletedBreakTime` to now (logged as "Break auto-detected via idle reset").
2. `breakTime = now + (isPostpone ? postponeLengthSeconds : breakFrequencySeconds)`. The raw setting is used here, so a postpone length of 0 means "now".
3. Rebuild the tray.

The idle notification reads "Break automatically detected" with body "Away for HH:MM:SS", measured from `idleStart` to now.

### 4.4 The Tick (every 1000 ms)

Exact order, inside `try { ... } finally { lastTick = now }`:

1. **Working-hours entry.** If the previous tick was outside working hours and this one is inside, reset `lastCompletedBreakTime` ("Reset time since last break [working-hours]"). On the first tick `wasInWorkingHours` equals the current value.
2. Compute `shouldHaveBreak` (this calls `checkIdle`, which may set `lockStart`).
3. Compute `gap = |now - lastTick|` in seconds (0 on the first tick), `freq = breakFrequencySeconds || 1`, and `lockSeconds = now - lockStart` when locked.
4. **Clock-gap and lock reconciliation**, first match wins:
   - **4a. Suspension:** `gap > freq`: clear `lockStart`, set `breakTime = null`, reset `lastCompletedBreakTime` ("Break auto-detected via system suspension"). No idle notification.
   - **4b. Long lock:** `lockStart` set and `lockSeconds > freq`: clear `idleStart` and `lockStart`. This suppresses the idle notification after a lock longer than a whole interval.
   - **4c. Short suspension:** `gap > idleResetSeconds`: if `idleStart` is not set, clear `lockStart` and set `idleStart = lastTick`; then call `scheduleNextBreak()`, which performs the idle reset of 4.3. This branch runs regardless of `idleResetEnabled` (only the notification depends on it).
5. **Suppress:** if `!shouldHaveBreak && !havingBreak && breakTime`: if `checkIdle()` is true, set `idleStart = now - idleResetSeconds` (the moment input actually stopped). Set `breakTime = null`, rebuild the tray, return.
6. **Arm:** if `shouldHaveBreak && !breakTime`: `scheduleNextBreak()`, return.
7. **Fire:** if `shouldHaveBreak` and `now > breakTime`: `doBreak()`.

Consequences worth stating explicitly:

- Leaving working hours, disabling breaks, or going idle all *drop* the scheduled break (step 5). Returning always schedules a **full** interval from the moment of return (step 6). There is no pause and resume of a partially elapsed interval.
- Only idleness (or a lock longer than `idleResetSeconds`) records `idleStart`, so only those produce an idle reset when the user returns. Disabling and re-enabling resets "time since last break" through `setSettings`. Entering working hours resets it through step 1.
- While a break is on screen (`havingBreak`), steps 5 to 7 do nothing. The tick keeps running and step 4 can still change `breakTime` and `lastCompletedBreakTime`.

### 4.5 Idle and Lock Semantics in Time

For an `idleResetLengthSeconds` of R and a frequency of F (with R < F):

**TABLE 4.2 — Away Behaviour**

| Situation | Effect |
|-----------|--------|
| No input for R s (screen unlocked), Smart Breaks on | `idle` reported; step 5 drops `breakTime`, sets `idleStart`; tray shows "Idle"; on return, step 6 schedules F and performs the idle reset |
| No input, Smart Breaks off | Never idle; break fires on time even if the user is away |
| Screen locked, first R s | `checkIdle` false, so a break that falls due **can still fire** while locked (windows appear behind the lock screen) |
| Screen locked longer than R | Treated as idle whatever the Smart Breaks setting; same as the first row |
| Screen locked longer than F | Step 4b clears `idleStart` and `lockStart`; the next tick restarts `lockStart`; the cycle repeats while locked. On unlock the outcome depends on where in that cycle the unlock falls: either an idle reset (with notification if enabled) or a fresh schedule without resetting "time since last break" |
| Sleep longer than F | Step 4a: full reset, no notification |
| Sleep between R and F | Step 4c: idle reset, notification if enabled, `idleStart` taken as the last tick before sleep |
| Sleep shorter than R | Ignored; the scheduled `breakTime` stands and fires on the first tick after wake if overdue |

### 4.6 Firing a Break: `doBreak()`

1. `havingBreak = true`.
2. If the type is Notification, or `immediatelyStartBreaks`, or `startedFromTray`: `startBreakTracking()` (sets `currentBreakStartTime = now`).
3. **Notification type:** show "Time for a break!" with `stripHtml(breakMessage)` (`<br>` becomes a space, other tags removed, trimmed); if `soundType` is not None, broadcast `SOUND_START_PLAY(soundType, breakSoundVolume)`; mark the break completed; `havingBreak = false`; `scheduleNextBreak()`. The whole break is instantaneous and `breakTitle` is not used.
4. **Popup type:** `createBreakWindows()`. The rest is driven by the windows (4.7).
5. Rebuild the tray.

`startBreakNow()` (tray) sets `startedFromTray = true` and `breakTime = now`, then calls `doBreak()` directly. It bypasses `breaksEnabled`, working hours and idleness.

### 4.7 The Popup Break Flow

Drawn in full in `diagram-popup-break-orchestration.mmd`.

**TABLE 4.3 — Popup Phases**

| Phase | Entered when | Duration | Shows | Exits by |
|-------|-------------|----------|-------|----------|
| Strip: grace | Break windows mount (after a fixed 1000 ms init delay) | 0 to 60 s | "Start your break when ready..." and "Nm since last break"; buttons Start, Snooze (conditional), Skip (conditional) | Start, Snooze, Skip, or time |
| Strip: countdown | 60 s after mount | 60 to 120 s | "Break starting in Ns..." (seconds rounded up) and a fill growing left to right at 15 percent text-colour opacity | Start, Snooze, Skip, or 120 s |
| Break | `BREAK_START` broadcast, or immediately if `immediatelyStartBreaks` or `startedFromTray` | `breakLengthSeconds` | Title, message, mm:ss remaining, progress bar, End or Cancel button if `endBreakEnabled` | End time reached, or End or Cancel pressed |
| Closing | `BREAK_END` broadcast, Snooze or Skip | 500 ms | Fade and slide-out | `window.close()` |

Rules:

- **Snooze availability:** `postponeBreakEnabled && getAllowPostpone() && !immediatelyStartBreaks`, where `getAllowPostpone() = !postponeLimit || postponedCount < postponeLimit`. A limit of 0 means unlimited.
- **Skip availability:** `skipBreakEnabled && !immediatelyStartBreaks`.
- **Snooze** (`BREAK_POSTPONE("snoozed")`): `postponedCount++`, `havingBreak = false`, `scheduleNextBreak(true)`, so the next break is `postponeLengthSeconds` away.
- **Skip** (`BREAK_POSTPONE("skipped")`): `postponedCount++` too, `havingBreak = false`, `scheduleNextBreak()` with the full frequency. A skip therefore consumes snooze allowance until the count is reset.
- **Countdown over** triggers `BREAK_START` only from the primary window (`windowId` 0 or absent), so it is issued once even with several displays. **Start** triggers it from whichever window was clicked.
- `BREAK_START` (main): `startBreakTracking()` (restarts `currentBreakStartTime`), computes `breakEndTime = now + breakLengthSeconds * 1000`, and broadcasts it. Every break window adopts that shared end time, leaves the strip, and asks for `BREAK_WINDOW_RESIZE`.
- When the strip is skipped (immediate or tray), no `BREAK_START` is sent; each window computes its own end time from `BREAK_LENGTH_GET` (unsynchronised by a few milliseconds).
- **Start sound** plays when the break phase mounts, from the primary window only, once. **End sound** plays when the primary window ends the break, naturally or by the button. Snooze and Skip play no sound.
- **Natural end:** the first window whose 50 ms tick passes the end time calls `BREAK_TRACKING_COMPLETE(ms since that component mounted)` and then ends the break. `BREAK_END` is broadcast; all windows fade and close 500 ms later.
- **Manual end:** the button calls the same end routine but does **not** report a duration; completion is then decided in `endPopupBreak` from `currentBreakStartTime`.
- **Window closed** (any break window): close all other break windows, clear the list, call `endPopupBreak()`, and on macOS call `app.hide()` to return focus to the previous app.

### 4.8 Completion Tracking and `endPopupBreak()`

`completeBreakTracking(ms)` does nothing if `currentBreakStartTime` is null. Otherwise, if `ms >= breakLengthSeconds * 500`, it resets `lastCompletedBreakTime` ("Break completed ..."); else it logs "Break too short". Either way it clears `currentBreakStartTime`, so later calls in the same break are no-ops.

`endPopupBreak()`:

1. If `currentBreakStartTime` is set, apply `completeBreakTracking(now - currentBreakStartTime)`.
2. `havingBreak = false`, `startedFromTray = false`.
3. If `breakTime` is null or not in the future: `postponedCount = 0`, `scheduleNextBreak()` (full frequency). If it is in the future (a snooze or skip already rescheduled it, or settings were saved during the break), keep it and keep `postponedCount`.
4. Rebuild the tray.

Because every closing window fires `closed`, `endPopupBreak` can run several times per break; the second and later calls find a future `breakTime` and only clear flags, so the function is effectively idempotent.

The button label follows the same 50 percent threshold: "Cancel Break" while progress is below 0.5, "End Break" from 0.5. Cancelling therefore never counts as a completed break, and ending after half the break always does.

### 4.9 Settings Changes

`SETTINGS_SET` calls `setSettings(settings)`:

1. If `autoLaunch` changed, apply it to the OS.
2. Persist.
3. If breaks went from disabled to enabled, reset `lastCompletedBreakTime`.
4. `initBreaks()`: schedule a full interval from now if enabled, and restart the tick interval.
5. Rebuild the tray.

Saving any setting (even a colour) restarts the countdown to the next break. `postponedCount` is not reset by saving.

### 4.10 Time Since Last Break

`getTimeSinceLastBreak()` and `getTimeSinceLastCompletedBreak()` are identical: whole seconds since `lastCompletedBreakTime`. **TABLE 4.4** lists every event that resets it.

**TABLE 4.4 — Resets of `lastCompletedBreakTime`**

| Trigger | Log context |
|---------|-------------|
| App start (module load) | — |
| Popup break completed (at least 50 percent) | "Break completed [duration=..] [required=..]" |
| Notification break fired | "Break completed [type=notification]" |
| Idle reset on return | "Break auto-detected via idle reset" |
| Sleep longer than one interval | "Break auto-detected via system suspension" |
| Entering working hours | "Reset time since last break [working-hours]" |
| Breaks enabled after being disabled | "Reset time since last break [enable]" |
