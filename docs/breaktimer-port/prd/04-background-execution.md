# Chapter 4
## BACKGROUND EXECUTION, BOOT AND IDLE DETECTION

The lifecycle is drawn in `diagram-android-service-lifecycle.mmd`. Desktop reference: Study Chapter 3.

### 4.1 The Foreground Service

**FR-BG-1** (must) `BreakService` is a foreground service declared with `android:foregroundServiceType="specialUse"` and the property `android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE` set to a plain description, for example "Schedules and shows user-configured rest breaks during the user's working hours". The app holds `FOREGROUND_SERVICE` and, on API 34 and later, `FOREGROUND_SERVICE_SPECIAL_USE` (both normal permissions).

**FR-BG-2** (must) The service calls `ServiceCompat.startForeground` with the status notification and `FOREGROUND_SERVICE_TYPE_SPECIAL_USE` (API 34 and later; no type argument below API 29) within the first second of `onStartCommand`, before starting the engine, so the 5-second deadline is never at risk.

**FR-BG-3** (must) `onStartCommand` returns `START_STICKY`. `onTaskRemoved` (user swipes the app from Recents) does nothing: the service keeps running, as BreakTimer keeps running when its Settings window closes.

**FR-BG-4** (must) Why `specialUse`: `dataSync` is limited to 6 hours a day from Android 15 and cannot start from `BOOT_COMPLETED`; `shortService` stops after about 3 minutes; `health`, `location`, `connectedDevice` and the others need permissions or hardware unrelated to break reminders. `specialUse` is exempt from the Android 15 boot restriction and has no runtime limit. Google Play requires a written justification for it in the Play Console; that text is prepared in milestone M7 (Chapter 8).

### 4.2 Start Paths

**TABLE 4.1 — Service Start Paths**

| Trigger | Component | Allowed from background because | Condition |
|---------|-----------|--------------------------------|-----------|
| Device boot | `BootReceiver` on `BOOT_COMPLETED` | Boot broadcast exemption; `specialUse` is permitted from boot on Android 15 and later | `autoLaunch` true in `settings.json` |
| App updated | `BootReceiver` on `MY_PACKAGE_REPLACED` | Same exemption list | Service was running before the update (flag in `runtime.json`) |
| User opens the app | `MainActivity.onCreate` | App is in the foreground | Always, including after Quit (like launching BreakTimer again) |
| Command from tile, shortcut or notification action | `EngineHub` | User interaction with the app's UI surfaces | Service not running |
| Process restart | System, `START_STICKY` | System-initiated restart | Not after Quit |
| Watchdog | WorkManager periodic worker, 15 min | Only if the app is exempt from battery optimisation; otherwise the start throws `ForegroundServiceStartNotAllowedException` | Service should be running and is not |

**FR-BG-5** (must) `LOCKED_BOOT_COMPLETED` is not used: before first unlock, credential-encrypted storage (where `settings.json` lives) is not readable, and no break is shown before unlock anyway.

**FR-BG-6** (must) When the watchdog cannot start the service, it posts a notification on channel `service` ("Blink stopped. Tap to resume breaks."), whose tap starts the service from a foreground context, and logs the exception. It never retries in a loop.

**FR-BG-7** (must) The overlay is never used as a way to start the service (the Android 15 rule that a visible overlay must exist first makes that path unreliable); the service always starts before any overlay is shown.

### 4.3 Engine Start Sequence

1. `BreakService` creates (or reuses) the headless engine from the `FlutterEngineGroup` with entrypoint `engineMain`.
2. `engineMain` loads `settings.json` (create from defaults if missing), validates and migrates it (Chapter 5.9).
3. It restores `runtime.json` if the snapshot belongs to the current boot session (`Settings.Global.BOOT_COUNT` matches) and the last stop was not a Quit; otherwise it starts fresh with `lastCompletedBreakTime = now` (the desktop behaviour at app start).
4. It runs `initBreaks` (Study 4.4): schedules a break if enabled and starts the ticker if the screen is interactive.
5. It signals `ready` to the hub, which flushes queued commands.
6. The service registers `ScreenStateMonitor` and posts the first status notification.

### 4.4 Ticking Only While the Screen Is On

**FR-BG-8** (must) The engine runs `tick()` every 1000 ms only while `PowerManager.isInteractive()` is true. On `ACTION_SCREEN_OFF` it stops the ticker, saves `runtime.json` and does nothing else. On `ACTION_SCREEN_ON` and `ACTION_USER_PRESENT` it runs one tick immediately and restarts the ticker. On `ACTION_TIME_CHANGED` and `ACTION_TIMEZONE_CHANGED` it ticks immediately.

**FR-BG-9** (must) No wake lock, no `AlarmManager` alarm and no exact alarm is used. Nothing observable happens while the screen is off (no break can be shown on an off screen), so there is nothing to wake for. Disable timers and working-hour boundaries are evaluated on the next tick, which is exactly when the user can see the result.

Equivalence with desktop: on desktop the tick keeps running while locked; on Android it pauses while the screen is off, and the first tick after the screen comes on sees a wall-clock gap equal to the off period. **TABLE 4.2** shows that the same algorithm yields the same outcome.

**TABLE 4.2 — Screen-Off Period L versus Desktop Lock or Sleep**

| L (R = idle time, F = frequency) | Desktop outcome (Study Table 4.2) | Android outcome with paused ticker | Same? |
|---------------------------------|-----------------------------------|------------------------------------|-------|
| L at most R | No reset; a due break fires (behind the lock on desktop) | No reset; a due break fires when the device is unlocked (FR-ENG-14) | Yes, minus E8 (fixed) |
| R < L at most F | Idle reset on return, notification if enabled | Gap rule 4c: `idleStart = lastTick`, idle reset, notification if enabled | Yes |
| L > F | Sleep: reset without notification. Lock: timing-dependent (E9) | Gap rule 4a: reset without notification | Yes for sleep; deterministic for lock |

### 4.5 Idle and Lock Detection

**FR-BG-10** (must) While ticking, the platform reports `IdleState`:

**TABLE 4.3 — IdleState Mapping**

| Condition | `IdleState` |
|-----------|-------------|
| Screen interactive, keyguard not locked | `active` |
| Screen interactive, keyguard locked (lock screen showing, including a dream or screensaver over the keyguard) | `locked` |
| Screen not interactive | not observed (ticker paused) |
| Query failed | `unknown` (treated as not idle, as on desktop) |

Keyguard and call state are read by polling every 2 s while the screen is on (plus every screen and time broadcast): the keyguard listener API needs a privileged permission, and one poll serves every API level. The engine's `checkIdle` is the desktop function unchanged (Study 4.2); it receives this value instead of `getSystemIdleState`.

**FR-BG-11** (must) `idle` is never reported in the first release. Consequence, stated in the UI helper text (Chapter 6.3): on Android, "Smart Breaks" detects breaks from the screen being off or locked; the Smart Breaks switch controls the "automatically detected" notification and is kept for settings compatibility. Desktop behaviour E6 and E7 (lock and sleep count even with Smart Breaks off) is preserved. See Chapter 10, D3 and D4.

**FR-BG-12** (should) If the process was dead while the screen was off, the restored `lastTick` still yields the correct gap. To bound the error when the process dies while the screen is on, `runtime.json` is also saved every 30 s while ticking.

### 4.6 Runtime Snapshot

**FR-BG-13** (must) `runtime.json` holds: `bootCount`, `lastStopWasQuit`, `serviceWasRunning`, `breakTime`, `havingBreak`, `postponedCount`, `idleStart`, `lockStart`, `lastTick`, `startedFromTray`, `lastCompletedBreakTime`, `currentBreakStartTime`, and the active `BreakSession` (phase, phase start time, end time) if a break is on screen. All times are epoch milliseconds of the wall clock, matching the desktop's `Date` arithmetic.

**FR-BG-14** (must) It is written atomically (write to a temporary file, then rename) on every state-changing input, on `SCREEN_OFF`, every 30 s while ticking and in `onDestroy`.

**FR-BG-15** (must) On restore with `havingBreak` true: if the overlay permission is still granted, re-show the overlay at the correct phase computed from the stored times (strip phase from elapsed time; break phase from end time); if the break's end time has passed, apply `endPopupBreak` semantics without sounds.

### 4.7 Status Surfaces While in Background

**FR-BG-16** (must) The status notification (channel `status`, `IMPORTANCE_LOW`, ongoing, no sound, no badge) is updated only when its text changes, replicating the 5-second tray refresh rule (Study 3.5): minute to next break changed, disable text changed or status line changed. Updates happen on ticks, so they stop with the screen.

**FR-BG-17** (must) On Android 14 and later the user can dismiss the status notification; the service keeps running, and the notification is posted again at the next status change. If `POST_NOTIFICATIONS` is denied (API 33 and later), the service still runs (its notification is visible only in the system's active-apps list) and the tile and home screen remain the status surfaces.

### 4.8 Quit

**FR-BG-18** (must) "Quit" (home screen menu) asks for confirmation ("Quit Blink? Breaks stop until you open Blink again or restart your device."), then cancels the watchdog, closes any overlay, writes `lastStopWasQuit = true`, stops foreground and stops the service. The next app launch or boot (if `autoLaunch`) starts it again, matching desktop Quit followed by a login or manual start.

**FR-BG-19** (must) A stop from the Android 14 Task Manager ("Stop" on active apps) is treated like Quit: no automatic restart until the user opens the app or reboots.

### 4.9 Battery Optimisation and OEM Restrictions

**FR-BG-20** (should) Onboarding and the System tab show battery guidance: whether `isIgnoringBatteryOptimizations` is true, a button opening `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`, and short device-specific notes for manufacturers known to stop background services (Xiaomi and Redmi "Autostart", Samsung "Never sleeping apps", Huawei "App launch", OnePlus, Oppo and Vivo battery managers). The app does not use `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (Google Play policy reserves it for narrow cases).

**FR-BG-21** (must) Being exempt is optional: the design works without it, because ticking only matters while the screen is on and Doze only applies while it is off. The exemption only makes the watchdog able to restart a killed service silently.

### 4.10 Non-Functional Requirements

**TABLE 4.4 — Background NFRs**

| ID | Requirement |
|----|-------------|
| NFR-1 | Cold start of the service to first status notification under 1 s on the reference devices |
| NFR-2 | Reference devices: Pixel (Android 16), Samsung Galaxy (One UI on Android 15), Xiaomi (HyperOS on Android 14), and an Android 8.0 or 9 device or emulator for the minimum API |
| NFR-3 | With the screen off, no CPU wake-ups attributable to the app; under 1 percent battery per 24 h |
| NFR-4 | No crash or ANR in a 72-hour soak test with a 1-minute frequency and 10-second breaks |
| NFR-5 | Engine memory under 40 MB resident (headless engine plus isolate) |
