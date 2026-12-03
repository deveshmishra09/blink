# Chapter 3
## BACKGROUND EXECUTION LIFECYCLE AND OS INTEGRATION

### 3.1 Overview

BreakTimer is a long-running background agent. It has no main window, it does not quit when its windows close, and it is started by the operating system at login. The full sequence is drawn in `diagram-boot-lifecycle.mmd`.

### 3.2 Process Start and Single Instance

1. `index.ts` calls `app.requestSingleInstanceLock()` at import time.
2. If the lock is not obtained, the new process logs "App already running" and calls `app.exit()`. Electron delivers `second-instance` to the running process, which opens (or re-shows) the Settings window. The command line and working directory are logged but **not interpreted**.
3. On macOS, `activate` (for example clicking the app in Finder or Launchpad while it runs) also opens Settings.
4. `window-all-closed` has an empty handler, which overrides Electron's default quit-on-last-window behaviour. Closing Settings leaves the app running in the tray.

### 3.3 The `ready` Sequence

**TABLE 3.1 — Boot Sequence on `app.ready`**

| Step | Action | Condition |
|------|--------|-----------|
| 1 | `app.setAppUserModelId("com.tomjwatson.breaktimer")` | Windows only; required for notifications |
| 2 | `app.dock.hide()` | macOS; also `LSUIElement = 1` in the bundle, so no Dock icon |
| 3 | Read `appInitialized` | always |
| 4 | `setAutoLauch(true)` and `createSettingsWindow()` | first run only; auto-launch skipped in development |
| 5 | `initBreaks()` | always; schedules the first break if enabled and starts the 1 s tick |
| 6 | `initTray()` | always; builds the tray and starts the 5 s refresh |
| 7 | `createSoundsWindow()` | always |
| 8 | `checkForUpdates()` | production only |

`appInitialized` is **not** set at boot. It becomes `true` only when the user presses "Understood, let's go!" in the welcome modal (`APP_INITIALIZED_SET`). If the user closes the Settings window without pressing it, the next launch is treated as a first run again, which re-enables auto-launch and re-opens Settings.

Note that the in-memory `lastCompletedBreakTime` is initialised when `breaks.ts` is first imported, so "time since last break" always starts at zero when the app starts.

### 3.4 Start at Login

`auto-launch.ts` wraps the `auto-launch` package with the name `BreakTimer`. On Linux AppImage builds it passes `process.env.APPIMAGE` as the path so the login entry points at the AppImage, not the temporary mount. It is a no-op in development. It is called:

- at first run with `true`;
- from `setSettings` whenever the saved `autoLaunch` value differs from the stored one.

The Snap package ignores this path: `snap.autoStart` is set in the electron-builder configuration and the renderer hides the whole System tab when `processEnv.SNAP` is defined.

### 3.5 Tray Residency

`initTray` creates one `Tray`. Icons are platform-specific: a template image (`tray-IconTemplate.png`, with @2x and @3x variants) on macOS so the menu bar can tint it, and `icon.png` elsewhere. On Windows a left click is bound to `popUpContextMenu()` because Windows shows the menu only on right click by default. The menu is rebuilt (and re-set, which Linux requires) on every `buildTray()` call. Menu content is in Chapter 6 and `diagram-tray-menu.mmd`.

`buildTray()` is called from many places: every `scheduleNextBreak`, every `resetTimeSinceLastBreak`, `doBreak`, `endPopupBreak`, the idle branch of the tick, `SETTINGS_SET`, tray actions, and the 5-second refresh whenever (a) the disable countdown text changes, (b) the macOS title text changes, or (c) the number of whole minutes to the next break changes.

### 3.6 Disable Timers

The tray offers timed disables. `disableBreaksFor(ms)` sets `breaksEnabled = false` through `setSettings` and stores `disableEndTime = Date.now() + ms` in the persisted store. Because both values are persisted, a timed disable **survives a restart**. The 5-second tray interval calls `checkDisableTimeout()`, which, once `Date.now() >= disableEndTime`, clears `disableEndTime` and saves `breaksEnabled = true`. "Rest of day" computes the distance to 23:59:59 local time today. "Enable" clears `disableEndTime`. Disabling while a break is on screen closes the break windows first.

### 3.7 Notifications

`showNotification(title, body, onClick?, forceClose = true)` creates an Electron `Notification`:

- icon: the tray `icon.png` on Windows and Linux, none on macOS (the app icon is used);
- `silent: true` except on Windows (the app plays its own sounds);
- if `forceClose` and not macOS, the notification is closed after 5000 ms (the code comment says 10 seconds, the value is 5);
- optional click handler.

Three notifications exist: the notification-mode break ("Time for a break!" with the HTML-stripped message), the natural-break notice ("Break automatically detected", "Away for HH:MM:SS") and the Windows update notice.

### 3.8 Auto-Update

Only in production. On macOS and Linux, `autoUpdater.checkForUpdatesAndNotify()` downloads and installs from GitHub releases. On Windows, where the installer is unsigned and cannot self-update, `autoDownload` is off; on `update-available` a persistent notification ("Update Available", "A new version of BreakTimer is available. Click to download.") opens the latest `BreakTimer.exe` URL when clicked. Errors are logged and never shown.

### 3.9 Logging

`electron-log` writes `main.log` (Linux `~/.config/BreakTimer/logs`, macOS `~/Library/Logs/BreakTimer`, Windows `%APPDATA%\BreakTimer\logs`). Every IPC call, every schedule decision (with frequency, postpone length and target time), every break start, end, snooze, skip, completion and reset context string is logged. These context strings ("Break auto-detected via idle reset", "Reset time since last break [working-hours]", "Break auto-detected via system suspension", and so on) are a useful oracle for parity tests.

### 3.10 Shutdown

The only exit path is the tray **Quit** item, which calls `app.exit(0)` on the next turn of the event loop. There is no state to flush: runtime scheduler state is deliberately in memory and lost; settings are already persisted on every change. Operating system shutdown terminates the process the same way.

### 3.11 Lifecycle Summary

**TABLE 3.2 — Lifecycle Events and Responses**

| Event | Response |
|-------|----------|
| OS login | Auto-launch starts the app; boot sequence of Table 3.1 |
| Second launch | Running instance opens Settings |
| macOS `activate` | Open Settings |
| All windows closed | Nothing; keep running |
| System sleep and wake | Detected by the tick as a clock gap (Chapter 4.6) |
| Screen lock | `powerMonitor` reports `locked` (Chapter 4.5) |
| Timed disable expires | Re-enabled within 5 s by the tray interval |
| Update available | Install (macOS, Linux) or notify (Windows) |
| Tray Quit | `app.exit(0)` |
