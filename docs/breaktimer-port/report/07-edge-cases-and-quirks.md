# Chapter 7
## EDGE CASES, QUIRKS AND VERIFIED DEFECTS

### 7.1 Purpose and Classification

A 1:1 port must reproduce intended behaviour, not accidents. Every item below was verified by reading the code path end to end. Each carries a disposition that the PRD follows:

- **Preserve**: intended or harmless behaviour that users may rely on; reproduce exactly.
- **Fix**: a defect; the port implements the evident intent and records the deviation in the parity checklist.
- **Drop**: dead code or documentation drift; nothing to port.

### 7.2 Scheduler Edge Cases

**TABLE 7.1 — Scheduler Edge Cases**

| ID | Behaviour | Evidence | Disposition |
|----|-----------|----------|-------------|
| E1 | Frequency or idle time of 0 is treated as 1 s | `getSecondsFromSettings` | Preserve |
| E2 | Postpone length of 0 schedules the next break for "now", so a snooze re-fires on the next tick | `scheduleNextBreak(true)` uses the raw value | Preserve (validation in the UI is optional, PRD 10) |
| E3 | Break length of 0 ends the break on its first progress tick | `break-progress.tsx` | Preserve |
| E4 | Returning from idle, disabled or out-of-hours always schedules a full interval (no resume) | tick steps 5 and 6 | Preserve |
| E5 | **Skip increments `postponedCount`**, so skipping consumes snooze allowance until the next completed cycle or idle reset | `postponeBreak` | Preserve (documented behaviour; the count resets on the next natural break end) |
| E6 | A screen lock counts as an away period **even with Smart Breaks off** once it exceeds the idle time | `checkIdle` locked branch | Preserve |
| E7 | A clock gap between idle time and frequency performs an idle reset even with Smart Breaks off (only the notification is suppressed) | tick step 4c | Preserve |
| E8 | During the first `idleResetLengthSeconds` of a lock, a due break still fires and its windows appear behind the lock screen | `checkIdle` returns false on first locked sample | Fix on Android: a break is not shown while the device is locked; it is deferred (PRD 5.6) |
| E9 | Locked for longer than one interval: `idleStart` and `lockStart` are cleared every interval, so the unlock outcome (idle reset or plain reschedule) depends on timing | tick step 4b | Preserve semantics through the same algorithm; tests pin both outcomes |
| E10 | Saving any setting restarts the countdown | `setSettings` calls `initBreaks` | Preserve |
| E11 | Saving during a break schedules a future `breakTime`, so when the break ends `postponedCount` is not reset | `endPopupBreak` keeps future times | Preserve |
| E12 | "Start break now" ignores the enabled switch, working hours and idleness | `startBreakNow` | Preserve |
| E13 | `endPopupBreak` runs once per closed window; later calls are no-ops in effect | `windows.ts` closed handler | Preserve the effect (run once) |
| E14 | Time since last break keeps counting while breaks are disabled | `lastCompletedBreakTime` | Preserve |
| E15 | `buildTray()` calls `checkIdle()`, which can set `lockStart` outside the tick | `tray.ts` | Fix: status rendering must be side-effect free (PRD 5.3) |
| E16 | Runtime state is lost on restart | Chapter 5.7 | Adapt on Android with a runtime snapshot (PRD 4.6) |

### 7.3 Disable and Settings Edge Cases

**TABLE 7.2 — Disable and Settings Edge Cases**

| ID | Behaviour | Evidence | Disposition |
|----|-----------|----------|-------------|
| E17 | A timed disable survives restart because both `breaksEnabled` and `disableEndTime` are persisted | `store.ts` | Preserve |
| E18 | **Stale disable timer:** disable for 1 hour from the tray, enable from the Settings window, disable again from Settings: `disableEndTime` was never cleared, so breaks re-enable when the original hour ends | `setSettings` does not touch `disableEndTime`; `checkDisableTimeout` | Fix: any change of `breaksEnabled` not made by a timed disable clears `disableEndTime` |
| E19 | Disable expiry is checked every 5 s, so re-enable can lag by up to 5 s | `initTray` | Preserve the intent (lag is not a feature) |
| E20 | "Rest of day" ends at 23:59:59, one second before midnight | `tray.ts` | Preserve |
| E21 | Unsaved Settings changes are discarded on close without a prompt | `settings.tsx` | Preserve (PRD may add a prompt as an enhancement, off by default) |
| E22 | Settings are written without validation | `ipc.ts` | Fix: validate on write in the engine |
| E23 | Shallow default merge does not repair a partially missing nested day object | `getSettings` | Fix: deep-validate on load |
| E24 | A migration that throws stops the chain but still saves the partial result | `migrateSettings` | Preserve the ordering logic; Android starts at the current schema (PRD 5.9) |

### 7.4 Working-Hours Edge Cases

**TABLE 7.3 — Working-Hours Edge Cases**

| ID | Behaviour | Evidence | Disposition |
|----|-----------|----------|-------------|
| E25 | Range ends are inclusive at minute resolution (18:00 range includes 18:00:59) | `checkInWorkingHoursAt` | Preserve |
| E26 | No overnight ranges; a range cannot cross midnight | same | Preserve |
| E27 | Setting a start at or after the end pushes the end to start + 30 min, which can exceed 23:59 (for example 23:45 gives an end of minute 1455, displayed as hour 24) | `time-range.tsx` | Fix: clamp the end to 23:59 |
| E28 | An end at or before the start is silently ignored | same | Preserve |
| E29 | Overlapping ranges are allowed | `.some()` check | Preserve |
| E30 | Entering working hours resets "time since last break"; leaving drops the scheduled break | tick | Preserve |

### 7.5 User-Interface Defects

**TABLE 7.4 — User-Interface Defects**

| ID | Behaviour | Evidence | Disposition |
|----|-----------|----------|-------------|
| D1 | **Remaining time double-counts hours** for breaks of an hour or more: `minutes` already holds total minutes, and the display shows `hours * 60 + minutes` (90 minutes left is shown as 150) | `break-progress.tsx` | Fix: show total minutes and seconds |
| D2 | Strip width counts the Snooze and Skip buttons from settings only, ignoring the snooze limit and immediate start, so the strip can be wider than its buttons | `createBreakWindows` | Fix: size from visible buttons |
| D3 | Every break window waits a fixed 1000 ms before initialising (code says `FIXME`) | `break.tsx` | Drop the delay |
| D4 | Idle notice format: exactly 60 s away reads "00:00:60"; exactly 60 min reads "00:60:..." (uses `>` not `>=`) | `createIdleNotification` | Fix: standard HH:MM:SS |
| D5 | Without a synchronised `BREAK_START` (immediate or tray start), each window computes its own end time | `break-progress.tsx` | Fix: the engine always issues one end time |
| D6 | Notification code comment says 10 s, timer is 5 s | `notifications.ts` | Preserve 5 s |

### 7.6 Documentation Drift and Dead Code

**TABLE 7.5 — Drift and Dead Code**

| ID | Item | Fact | Disposition |
|----|------|------|-------------|
| X1 | README: `breaktimer disable` and `breaktimer enable` on Linux | `second-instance` ignores `commandLine` | Drop as CLI; Android offers the same intent through shortcuts and the tile (PRD 6.7) |
| X2 | `CLAUDE.md`: "Circular progress border around Start button" | `outer-spinner.tsx` is never imported | Drop |
| X3 | `CLAUDE.md`: notification sizing "450px-550px" | actual 450, 500, 570 | Use Table 6.3 |
| X4 | `CLAUDE.md`: "50ms notification, 100ms break window updates" | reversed: strip 100 ms, break 50 ms | Use Table 2.4 |
| X5 | `createRgba` in `break/utils.ts` | unused | Drop |
| X6 | `store.setBreaksEnabled` | unused | Drop |
| X7 | `IpcChannel.Error` | never used | Drop |
| X8 | `"hidden"` branch in `handleTrayTextModeChange` | no option produces it | Drop |
| X9 | `getTimeSinceLastBreak` and `getTimeSinceLastCompletedBreak` | identical | Merge |
| X10 | `ui/collapsible.tsx`, `ui/separator.tsx`, dependency `@radix-ui/react-progress` | wrappers and a dependency that no screen imports | Drop |

### 7.7 Platform-Specific Behaviour

**TABLE 7.6 — Platform Differences on Desktop**

| Behaviour | macOS | Windows | Linux |
|-----------|-------|---------|-------|
| Tray title text | yes | no | no |
| Left click opens menu | default | bound explicitly | default |
| Notification sound | silent | system sound | silent |
| Notification auto-close 5 s | no | yes | yes |
| Dock icon | hidden | — | — |
| Focus returned after break | `app.hide()` | — | — |
| Auto-update | install | notify and link | install (AppImage); Snap via store |
| System tab | yes | yes | hidden under Snap |

Android has no tray, a single display in most cases, and no keyboard-idle signal. Chapter 2 of the PRD maps each row to its Android equivalent.
