# Chapter 2
## PLATFORM MAPPING: ELECTRON TO ANDROID

### 2.1 Principle

Each desktop primitive is mapped to the Android mechanism that delivers the same **user-observable outcome** under Android's background-execution rules. Where Android cannot deliver the same outcome, the row says so and names the chosen substitute; the deviation is listed again in Chapter 9.

### 2.2 Mapping Table

**TABLE 2.1 — Primitive Mapping**

| # | Desktop primitive (source) | Purpose | Android / Flutter equivalent | Parity |
|---|---------------------------|---------|------------------------------|--------|
| 1 | Electron main process (`index.ts`, `lib/*`) | Owns state and timing, survives window closes | `BreakService`: a foreground service of type `specialUse`, `START_STICKY`, hosting a **headless Flutter engine** that runs the Dart break engine (Chapter 3.3) | Full |
| 2 | `setInterval(tick, 1000)` | Scheduler clock | `Timer.periodic(1 s)` in the engine isolate, **running only while the screen is interactive**; screen-off periods are reconciled by the same clock-gap logic as desktop sleep (Chapter 4.4) | Full (by design, see Chapter 4.4 proof) |
| 3 | `app.requestSingleInstanceLock`, `second-instance` | One instance; relaunch opens Settings | Android guarantees one process per app; `MainActivity` uses `launchMode="singleTask"`; launcher tap opens Settings | Full |
| 4 | `window-all-closed` ignored | Keep running without windows | The FGS keeps the process alive independently of the activity | Full |
| 5 | `auto-launch` login item | Start at login | `BOOT_COMPLETED` receiver starts the FGS when `autoLaunch` is true; `MY_PACKAGE_REPLACED` restarts it after an update | Full |
| 6 | First run: enable auto-launch, open Settings, welcome modal | Onboarding | First launch opens the onboarding flow (welcome text, notification and overlay permissions, battery guidance), then Settings (Chapter 6.2) | Full, extended with permissions |
| 7 | `powerMonitor.getSystemIdleState(s)` = `idle` | No keyboard or mouse input for s seconds | **Screen non-interactive and not locked** (`PowerManager.isInteractive() == false`, keyguard not yet locked) maps to `idle`. Android exposes no global "no touch for s seconds" signal without an accessibility service (Chapter 4.5, Chapter 10 D3) | Substitute |
| 8 | `getSystemIdleState` = `locked` | Screen locked | `KeyguardManager.isKeyguardLocked()` true maps to `locked`; transitions observed through `ACTION_SCREEN_OFF`, `ACTION_SCREEN_ON`, `ACTION_USER_PRESENT` registered at run time in the service | Full |
| 9 | System sleep, detected as a clock gap | Suspension | Doze and CPU sleep while the screen is off produce the same wall-clock gap between ticks | Full |
| 10 | `Tray` icon and context menu | Always-visible status and quick actions | (a) the FGS **status notification** (ongoing, silent): title = status line, actions = Start break now, Disable or Enable, Settings; (b) **Quick Settings tile** "Breaks" (toggle, long-press opens Settings); (c) **app shortcuts** on the launcher icon: Start break now, Disable for 1 hour, Disable for rest of day; (d) the full menu, including every disable duration, About and Quit, in the app's home screen (Chapter 6.6) | Full, spread across surfaces |
| 11 | macOS tray title (time to next break or since last break) | Glanceable timer | Status notification title and the QS tile subtitle use the same compact format (Study 6.8) | Full on all devices (desktop: macOS only) |
| 12 | `BrowserWindow` Settings 580 x 625 | Configuration UI | `MainActivity` with a Flutter UI, same four tabs and cards, mobile layout | Full |
| 13 | Hidden Sounds window with Howler | Audio playback independent of UI | Native `SoundPool` in the service (preloaded, low latency), stream `USAGE_ASSISTANCE_SONIFICATION`, volume = `breakSoundVolume` | Full |
| 14 | Break `BrowserWindow`s, frameless, always on top, `focusable: false`, `showInactive` | Strip and break card over everything without stealing keyboard focus | `WindowManager` window of `TYPE_APPLICATION_OVERLAY` with `FLAG_NOT_FOCUSABLE`, content rendered by a dedicated Flutter engine (`overlayMain`) attached through a `FlutterView`; requires `SYSTEM_ALERT_WINDOW` | Full when permission granted |
| 15 | One break window per display, `windowId` 0 primary | Multi-monitor | One overlay on the default display; a second overlay per extra display through `DisplayManager` is optional (FR-OVL-10). Primary = default display | Full on single display |
| 16 | Strip window 450 to 570 x 80 at top + 50 | Non-blocking prompt | Overlay with `WRAP_CONTENT` height, gravity top, y offset 16 dp, width `min(screenWidth - 32 dp, visible-button width)`, `FLAG_NOT_TOUCH_MODAL` so touches outside reach the app below | Full |
| 17 | `BREAK_WINDOW_RESIZE`: full display (backdrop) or 500 x 300 centred | Blocking versus non-blocking break | `updateViewLayout`: `MATCH_PARENT` and touch-consuming when `showBackdrop`; centred `WRAP_CONTENT` card with `FLAG_NOT_TOUCH_MODAL` otherwise | Full |
| 18 | Break window close and `app.hide()` focus restore | Return to previous app | Removing the overlay returns the user to whatever was under it; nothing to restore | Full |
| 19 | Electron `Notification` (silent, 5 s auto-close) | Notification-mode break, idle notice | `NotificationCompat` on channel `breaks` (high importance, no channel sound; the app plays its own) and channel `natural_breaks` (default importance); `setTimeoutAfter(5000)` | Full |
| 20 | `ipcMain.handle` and `sendIpc` broadcast | Command and event transport | Pigeon-generated typed APIs; a Kotlin `EngineHub` routes commands to the engine and broadcasts events to every attached Flutter engine (Chapter 3.4) | Full |
| 21 | `contextBridge` preload | Restricted renderer API | Pigeon host APIs expose only the listed commands; views have no direct storage access | Full |
| 22 | `electron-store` `config.json` with migrations | Persistence | `settings.json` in app-private storage, written atomically by the engine only, with a `schemaVersion` and the same migration chain (Chapter 5.9) | Full |
| 23 | In-memory scheduler state | Fresh start on relaunch | `runtime.json` snapshot restored after a process restart within the same boot session; discarded after reboot or Quit (Chapter 4.6) | Adapted (deliberate) |
| 24 | `electron-updater` | Updates | Store updates (Google Play or the chosen channel); no in-app updater | Dropped (platform) |
| 25 | `electron-log` `main.log` | Diagnostics | Rolling log file in app-private storage (5 files of 1 MB), same context strings; "Share logs" action in About | Full |
| 26 | `dialog.showMessageBox` About | Version and links | About screen: name, version, website, source link, licence text | Full |
| 27 | Tray Quit, `app.exit(0)` | Stop the agent | "Quit" in the app menu: stops the service until the next app launch or boot (Chapter 4.8) | Full |
| 28 | `processEnv.SNAP` hides System tab | Package-specific UI | Not applicable; System tab always shown | Dropped (platform) |
| 29 | `app.setAppUserModelId`, `dock.hide`, `LSUIElement` | OS chrome | Not applicable | Dropped (platform) |
| 30 | README CLI `enable` and `disable` (not implemented, X1) | Scripted control | Exported intents `com.devzshx.blink.action.ENABLE` and `com.devzshx.blink.action.DISABLE` (with optional `minutes` extra), protected by a signature-level permission, backing the shortcuts and tile | Better than source |
| 31 | `framer-motion` animations | Polish | Flutter implicit animations with the same durations and curves (Study Table 6.5) | Full |
| 32 | Inter font, Tailwind, shadcn/ui | Look | Inter bundled as a Flutter font asset; Material 3 components themed to match (neutral palette, 8 px radius); system light and dark theme for Settings | Equivalent |

### 2.3 Primitives with No Android Analogue

- **Keyboard-and-mouse idle.** Android offers no permission-free signal for "the user has not touched the screen for N seconds". The substitute (row 7) is sound because screens time out after inactivity (typically 30 s to 2 min); the effective idle time is therefore `screen timeout + idleResetLengthSeconds`. An opt-in accessibility-based detector is rejected for the first release (Chapter 10, D3).
- **Focus without capture.** Desktop break windows block the mouse but leave keyboard focus with the user's app. An Android overlay with `FLAG_NOT_FOCUSABLE` does the same for the soft keyboard and hardware keys, and the full-screen backdrop variant blocks touches, which is the mobile equivalent of blocking the mouse.
- **Lock screen.** Overlays are not drawn above the keyguard. Desktop windows could appear behind a lock (E8); Android defers instead (Chapter 5.6).
