# Chapter 9
## PARITY VERIFICATION CHECKLIST

Every row is a test. "Source" points to the Study; "Disp." is the disposition from Study Chapter 7 (P = preserve, F = fix, A = adapted for Android). Unless stated, F = frequency, R = idle reset length, L = break length, times use a simulated clock.

### A. Engine Scenarios (unit tests, milestone M1)

**TABLE 9.1 — Engine Parity**

| ID | Scenario | Expected | Source | Disp. |
|----|----------|----------|--------|-------|
| A01 | Init with breaks enabled | `breakTime = now + F`; log "Scheduling next break [isPostpone=false] ..." | 4.3 | P |
| A02 | Init with breaks disabled | `breakTime` null | 4.4 | P |
| A03 | Tick past `breakTime`, Popup | `ShowStrip`, `havingBreak` true, tracking not started | 4.6 | P |
| A04 | Tick past `breakTime`, Popup with immediate start | `ShowBreak` with end = now + L, tracking started, start sound | 4.6 | P |
| A05 | Tick past `breakTime`, Notification type | notification "Time for a break!" with stripped message, start sound unless NONE, `lastCompletedBreakTime = now`, next break now + F, `havingBreak` false | 4.6 | P |
| A06 | `soundType` NONE in A04 and A05 | no sound effect | 6.9 | P |
| A07 | Frequency 0 | treated as 1 s | E1 | P |
| A08 | Postpone length 0 then Snooze | the window close is applied in the same step, so `endPopupBreak` finds the snoozed time not in the future and schedules a full interval with the count reset (the desktop outcome depended on a 500 ms close racing the 1 s tick) | E2 | A |
| A09 | Snooze with limit 0 | always allowed | 4.7 | P |
| A10 | Snooze with limit 2: snooze, snooze, then third strip | Snooze hidden on third strip | 4.7 | P |
| A11 | Skip then Snooze with limit 1 | Snooze hidden (skip counted) | E5 | P |
| A12 | Snooze schedules postpone length; Skip schedules F | as stated, both close overlay, no sound | 4.7 | P |
| A13 | `immediatelyStartBreaks` on | Snooze and Skip unavailable regardless of settings | 4.7 | P |
| A14 | Strip grace 60 s then countdown to 120 s then auto start | phase changes at 60 s; `ShowBreak` at 120 s with one end time | 4.7 | P |
| A15 | Start pressed during grace | break starts with end = now + L, tracking restarted | 4.7 | P |
| A16 | Natural end | end sound, overlay closed, completed (duration at least L/2), `postponedCount = 0`, next = now + F | 4.8 | P |
| A17 | End pressed at 40 percent | label "Cancel Break"; not completed ("Break too short" logged); next = now + F | 4.8 | P |
| A18 | End pressed at 50 percent | label "End Break"; completed | 4.8 | P |
| A19 | `endPopupBreak` delivered twice | second has no effect | E13 | P |
| A20 | Settings saved during break | break stays; on end, future `breakTime` kept and `postponedCount` not reset | E11 | P |
| A21 | Start break now while disabled and outside hours | break starts; `startedFromTray` true; no strip | E12 | P |
| A22 | Start break now while having a break | rejected | 4.6 | P |
| A23 | Disable during break | overlay closed, `endPopupBreak` applied, breaks disabled | 3.6 | P |
| A24 | Working hours 09:00 to 18:00; 18:00:59 | in hours | E25 | P |
| A25 | 19:00:00 same day | out of hours; tick drops `breakTime` | E30 | P |
| A26 | Out to in transition | `lastCompletedBreakTime` reset; full F scheduled | E30 | P |
| A27 | Day disabled | out of hours all day | 4.2 | P |
| A28 | Two ranges 09:00 to 12:00 and 13:00 to 17:00; 12:30 | out | E29 | P |
| A29 | Sunday uses `workingHoursSunday` | as stated | 4.2 | P |
| A30 | Working hours disabled | always in hours | 4.2 | P |
| A31 | Clock gap > F (sleep) | `breakTime` reset, `lastCompletedBreakTime = now`, no notice; next tick schedules F (desktop test T2) | 4a | P |
| A32 | Clock gap > F while locked | same as A31 (desktop test T3) | 4a | P |
| A33 | R < gap at most F | idle reset: notice if enabled and notification on, `postponedCount = 0`, `lastCompletedBreakTime = now`, next = now + F | 4c | P |
| A34 | A33 with Smart Breaks off | reset happens, no notice | E7 | P |
| A35 | Gap at most R | no change; overdue break fires on next active tick | 4.5 | P |
| A36 | Locked samples for R + 1 s, Smart Breaks off | breakTime dropped, `idleStart = now - R` | E6 | P |
| A37 | Locked longer than F, then active | deterministic outcome pinned by test for each phase of the lock cycle | E9 | P |
| A38 | Break due while `locked` | not fired; fires on first `active` tick | E8 | F |
| A39 | Backward clock jump larger than F | treated as A31 (absolute gap) | 4.4 | P |
| A40 | Breaks disabled then enabled via settings | `lastCompletedBreakTime` reset; F scheduled | 4.9 | P |
| A41 | Any setting saved | countdown restarts at F | E10 | P |
| A42 | Timed disable 30 min | `disableEndTime` set; re-enabled on first tick after expiry | 3.6 | P |
| A43 | Rest of day at 15:00 | `disableEndTime` = 23:59:59 today | E20 | P |
| A44 | Tray-disable 1 h, settings enable, settings disable, wait 1 h | stays disabled | E18 | F |
| A45 | Status has no side effect on `lockStart` | compute status twice, state unchanged | E15 | F |
| A46 | Formatting table of PRD 5.7 | every function, boundaries 59, 60, 3599, 3600, 3660 s | 6.8, D1, D4 | P/F |
| A47 | Migrations v1 and v2 on desktop fixtures | migrated output equals desktop | 5.5 | P |
| A48 | Validation of every field of PRD Table 5.1 | invalid values replaced by defaults and logged | E22, E23 | F |
| A49 | Working-hours start 23:45 with end 23:50 | end becomes 23:59 | E27 | F |
| A50 | Time since last break keeps counting while disabled | as stated | E14 | P |

### B. Driver and Persistence (M2)

| ID | Scenario | Expected |
|----|----------|----------|
| B01 | Save settings, kill, restart | identical settings, `schemaVersion` 2 |
| B02 | Kill during write | previous file intact (atomic rename) |
| B03 | Process restart in same boot | `runtime.json` restored; `breakTime` and `postponedCount` kept |
| B04 | Reboot | runtime discarded; `lastCompletedBreakTime = start` |
| B05 | Restart after Quit | runtime discarded |
| B06 | Restart with break on screen, end not passed | overlay re-shown in correct phase |
| B07 | Restart with break end passed | `endPopupBreak` applied silently |
| B08 | Effects order | persist before platform effects; inputs never interleave |
| B09 | Log strings | desktop context strings present |

### C. Service and Background (M3, device)

| ID | Scenario | Expected |
|----|----------|----------|
| C01 | Boot with `autoLaunch` on (Android 15 and 16 with restriction enabled) | service running within 60 s of unlock, no `ForegroundServiceStartNotAllowedException` |
| C02 | Boot with `autoLaunch` off | not started |
| C03 | App update | service running again |
| C04 | Swipe from Recents | service keeps running |
| C05 | `adb shell am kill` | restarted (sticky or watchdog) and state restored |
| C06 | Screen off for 10 min with R = 5 min | on unlock: idle reset, notice if enabled |
| C07 | Doze forced for 2 h | on unlock: suspension reset, no crash |
| C08 | Screen off | no ticks logged until screen on |
| C09 | Status notification dismissed (Android 14+) | re-posted on next change |
| C10 | Notification permission denied | service runs; tile and Home show status |
| C11 | Quit | service stopped; not restarted by watchdog; boot or launch restarts |
| C12 | Time zone change | immediate tick; working hours evaluated in new zone |

### D. Settings UI (M4, widget tests)

| ID | Scenario | Expected |
|----|----------|----------|
| D01 | Every control of Study Table 6.2 | present with exact label and option list (Android deviations of PRD Table 6.2) |
| D02 | Every disabled rule of Study Table 6.2 | disabled exactly when stated |
| D03 | Snooze and Skip switches with immediate start | shown off and disabled |
| D04 | Save visibility | only when dirty; snackbar "Settings saved" |
| D05 | Reset colours | `#ffffff`, `#16a085`, opacity 0.7 |
| D06 | TimeInput | clamping, wrap, auto-advance, max 23:59:59 |
| D07 | Working hours: add, remove, last range, copy to days, validation | as Study 6.3 with fix E27 |
| D08 | Onboarding | cannot dismiss with Back; sets `appInitialized` at the end |
| D09 | Light and dark theme | goldens match |

### E. Overlay, Notifications, Sound (M5, device)

| ID | Scenario | Expected |
|----|----------|----------|
| E01 | Strip appears over another app | top, non-focusable, touches outside reach the app, keyboard stays with the app |
| E02 | Strip width | 450, 500, 570 dp by visible buttons, clamped to screen |
| E03 | Break with backdrop | full screen, touches blocked, colours and opacity correct |
| E04 | Break without backdrop | centred card, rest of screen usable |
| E05 | Home and Back during break | overlay stays |
| E06 | Animations | durations and curves per Study Table 6.5 (manual check with slowed animations) |
| E07 | Overlay permission missing | fallback notification with correct actions; Start opens `BreakActivity` |
| E08 | Revoke overlay during break | break ended cleanly |
| E09 | Notification-mode break | title, body, 5 s timeout, start sound |
| E10 | Sounds | start on break phase start; end on end; preview in Settings; volume applied; none on snooze or skip |
| E11 | Break ends while screen off | no end sound; overlay gone on screen on |
| E12 | Lock screen | no overlay above keyguard; break appears after unlock |
| E13 | Silent mode with `playSoundsWhenSilenced` off, then on | skipped and logged; then plays with alarm attributes |
| E14 | DND priority (alarms allowed) and Total silence with override on | plays; skipped and logged |
| E15 | Break due during a call | deferred; fires after the call; `postponedCount` unchanged |
| E16 | Call starts during strip | strip removed; fresh strip after call; no count |
| E17 | Call starts during break | overlay hidden; break resumes after call with remaining time; no sound during call |

### F. Quick Actions (M6)

| ID | Scenario | Expected |
|----|----------|----------|
| F01 | Tile tap | toggles; subtitle shows compact status |
| F02 | Tile long-press | opens Settings |
| F03 | Each app shortcut | performs its action, service started if needed |
| F04 | Status notification actions | Start break now, Disable 1 hour or Enable, Settings |
| F05 | Control intent from another app without permission | rejected |
| F06 | Home Disable sheet | all six durations work |
| F07 | Import desktop `config.json` | settings applied after migration and validation |

### G. Declared Deviations from Desktop

| ID | Deviation | Reason |
|----|-----------|--------|
| G1 | No keyboard-idle detection; screen-off and lock drive natural breaks | Platform (Chapter 2.3) |
| G2 | Breaks never shown while locked (E8 fixed) | Platform and correctness |
| G3 | Lock longer than F always resolves as suspension (E9 deterministic) | Paused ticker |
| G4 | No end sound when a break ends with the screen off | Nobody present (FR-ENG-11a) |
| G5 | Runtime state survives process restarts within a boot | Android kills processes (FR-BG-13) |
| G6 | Status text available on all devices, not only macOS | Notification and tile |
| G7 | Single display by default; extra displays optional | Platform |
| G8 | No in-app updater | Store distribution |
| G9 | Defects D1, D2, D3, D4, D5, E15, E18, E22, E23, E27 fixed; also `startedFromTray` is cleared after a notification-mode break (desktop leaves it set, so a later popup break would skip its strip); "Disable indefinitely" during a timed disable clears the timer (reachable on Android through shortcuts; the desktop tray hides Disable while disabled) | Study Chapter 7; found while porting |
| G10 | Strings mention notification shade and boot instead of tray and login | Platform wording |
