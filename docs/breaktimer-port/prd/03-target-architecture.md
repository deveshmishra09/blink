# Chapter 3
## TARGET ARCHITECTURE

### 3.1 Overview

The port keeps BreakTimer's central rule: **one owner of state and time, many thin views.** On Android the owner is a Dart *engine isolate* running inside a foreground service; the views are the Settings activity and the break overlay, each with its own Flutter engine. A small Kotlin layer provides what Dart cannot: the service, broadcast receivers, overlay windows, notifications, sound and the message hub. The design is drawn in `diagram-android-target-architecture.mmd`.

**TABLE 3.1 — Runtime Components**

| Component | Kind | Replaces | Lifetime |
|-----------|------|----------|----------|
| `BlinkApplication.kt` | `Application`; owns one `FlutterEngineGroup` | Electron `app` | process |
| `BreakService.kt` | Foreground service, type `specialUse` | Electron main process | from boot or first launch until Quit |
| Engine isolate (`engineMain`) | Headless `FlutterEngine` started by the service | `breaks.ts`, `store.ts`, tray logic | service |
| `EngineHub.kt` | Kotlin router over Pigeon APIs | `ipcMain`, `sendIpc`, preload | process |
| `MainActivity` engine (`main`) | `FlutterActivity` using an engine from the group | Settings window | while open |
| Overlay engine (`overlayMain`) | `FlutterEngine` rendered into a `FlutterView` inside a `TYPE_APPLICATION_OVERLAY` window | Break windows | per break |
| `ScreenStateMonitor.kt` | Run-time `BroadcastReceiver` | `powerMonitor` | service |
| `StatusNotification.kt`, `BreakNotifier.kt` | Notification builders | Tray, `notifications.ts` | service |
| `SoundPlayer.kt` | `SoundPool` | Sounds window and Howler | service |
| `BootReceiver.kt` | Manifest receiver | `auto-launch` | — |
| `BreaksTileService.kt` | `TileService` | Tray Enable and Disable | system-bound |
| `Watchdog` | WorkManager periodic worker, 15 min | (none; Android-specific resilience) | scheduled |

### 3.2 Dart Package Layout (`lib/`)

Clean Architecture with three layers and one dependency rule: `presentation` and `application` depend on `domain`; `domain` depends on nothing (no Flutter import, no I/O).

```
lib/
  main.dart                     entrypoint "main": Settings UI
  engine_main.dart              entrypoint "engineMain": headless engine (vm:entry-point)
  overlay_main.dart             entrypoint "overlayMain": break overlay UI (vm:entry-point)
  domain/
    settings.dart               Settings, WorkingHours, WorkingHoursRange, enums, defaults, validation
    break_state.dart            BreakState (Study Table 4.1 plus Android fields)
    idle_state.dart             IdleState { active, idle, locked, unknown }
    working_hours.dart          inWorkingHoursAt(now, settings)
    break_engine.dart           reducer: (state, settings, input) -> (state, effects)
    effects.dart                Effect sealed class (show overlay, play sound, notify, ...)
    formatting.dart             compact duration, "since last break", HH:MM:SS, mm:ss
    migrations.dart             schema migrations v1, v2 (Study Table 5.4)
  application/
    engine_driver.dart          owns the ticker, applies inputs, persists, dispatches effects
    settings_repository.dart    load, validate, migrate, atomic save of settings.json
    runtime_snapshot.dart       save and restore runtime.json
    disable_timer.dart          disableEndTime handling (Study 3.6, fix E18)
    logger.dart                 rolling file log with desktop context strings
  platform/
    pigeon/                     generated code (do not edit)
    engine_platform.dart        wraps host APIs used by the engine
    ui_platform.dart            wraps host APIs used by UI engines
  presentation/
    settings/                   tabs and cards (Chapter 6.3)
    onboarding/                 welcome and permissions (Chapter 6.2)
    home/                       status, quick actions, menu (Chapter 6.6)
    overlay/                    strip, break card, backdrop (Chapter 6.4)
    widgets/                    TimeInput, SettingsCard, colour picker, sound select
    theme.dart
pigeons/
  messages.dart                 Pigeon definitions (Chapter 3.4)
test/
  domain/                       engine scenario suite (Chapter 9, section A)
  application/                  driver, repository, snapshot tests
  presentation/                 widget tests for every card and overlay phase
integration_test/               device flows (Chapter 9, section E)
```

Kotlin lives in `android/app/src/main/kotlin/<package>/` with the components of Table 3.1.

### 3.3 Why a Headless Engine in the Service

Three options were considered:

**TABLE 3.2 — Engine Placement Options**

| Option | For | Against | Decision |
|--------|-----|---------|----------|
| A. Scheduler in Kotlin, Flutter for UI only | Native lifecycle | Domain logic in two languages; the desktop test scenarios would have to be written twice | Rejected |
| B. Scheduler in the UI isolate (`MainActivity`) | Simplest | Dies with the activity; violates the single-owner rule; the reason the existing `blink` prototype is not reusable | Rejected |
| C. Pure Dart engine in a headless engine owned by the FGS | One implementation of the rules, testable without a device, lives as long as the service | Needs a Kotlin hub between engines | **Chosen** |

`flutter_background_service` was evaluated as a ready-made version of option C. It is not used because the port needs control over the foreground service type (`specialUse` with its property), the start sequence required on Android 15 (Chapter 7) and the overlay engines, and because those are a small amount of Kotlin. The decision is revisited only if the Kotlin layer grows beyond Table 3.1.

### 3.4 Message Hub and Typed API (replaces IPC)

All cross-engine traffic goes through Pigeon-generated APIs and the Kotlin `EngineHub`. Directions:

- **UI to engine (commands):** UI engines call host API `EngineCommands`; the hub forwards to the engine isolate's Flutter API `EngineCommandHandler` and returns the reply (like `ipcRenderer.invoke`). If the engine is not running, the hub starts `BreakService` and queues the call until the engine signals ready (timeout 10 s, logged).
- **Engine to UI (events):** the engine calls host API `EngineEvents.emit`; the hub forwards each event to every attached UI engine (like `sendIpc`).
- **Engine to platform (effects):** host API `PlatformEffects` (overlay, sound, notifications, auto-launch flag, status).
- **Platform to engine (signals):** Flutter API `PlatformSignals` (screen state, overlay button presses, notification actions, tile and shortcut intents, permission changes).

**TABLE 3.3 — Desktop IPC Channel to Android API**

| Desktop channel | Android API | Notes |
|-----------------|-------------|-------|
| `SETTINGS_GET` | `EngineCommands.getSettings()` | Returns validated, migrated settings |
| `SETTINGS_SET` | `EngineCommands.setSettings(Settings)` | Validates (fix E22); same side effects (Study 4.9) |
| `APP_INITIALIZED_GET` and `_SET` | `EngineCommands.getAppInitialized()`, `setAppInitialized()` | |
| `ALLOW_POSTPONE_GET` | folded into `BreakSession` | The overlay receives one `BreakSession` snapshot (settings subset, allowPostpone, timeSinceLastBreak, startedFromTray, phase, endTime) instead of four calls; removes the 1 s init delay (D3) |
| `BREAK_LENGTH_GET` | folded into `BreakSession.endTime` | The engine always issues one end time (D5) |
| `TIME_SINCE_LAST_BREAK_GET` | `BreakSession.timeSinceLastBreakSeconds`; also `EngineCommands.getStatus()` | |
| `WAS_STARTED_FROM_TRAY_GET` | `BreakSession.startedFromTray` | |
| `BREAK_POSTPONE(action)` | `PlatformSignals.overlayAction(snooze or skip)` | Buttons are in the overlay engine, which calls `EngineCommands.postpone(action)` |
| `BREAK_START` (invoke and broadcast) | `EngineCommands.startBreak()`; event `BreakStarted(endTime)` | |
| `BREAK_END` (invoke and broadcast) | `EngineCommands.endBreak(reason)`; event `BreakEnded` | reason: natural, endButton |
| `BREAK_TRACKING_COMPLETE(ms)` | inside the engine | The engine measures duration itself from its own clock |
| `BREAK_WINDOW_RESIZE` | effect `ResizeOverlay(mode)` | The engine decides the geometry from `showBackdrop` |
| `SOUND_START_PLAY`, `SOUND_END_PLAY` | effect `PlaySound(type, start or end, volume)`; `EngineCommands.previewSound(type, volume)` for Settings | |
| (tray menu actions) | `EngineCommands.startBreakNow()`, `enable()`, `disable(durationOrNull)`, `restOfDay()`, `quit()` | Also reachable from notification actions, tile and shortcuts |
| (tray status) | event `StatusChanged(Status)` and effect `UpdateStatusNotification(Status)` | `Status` carries the same fields the tray menu shows (Study Table 6.7) |

### 3.5 State Management

- **Engine isolate:** no framework. `EngineDriver` holds the single `BreakState` and `Settings` and processes inputs sequentially from one stream, so no two inputs interleave (the desktop main thread gives the same guarantee).
- **UI isolates:** Riverpod (`flutter_riverpod`) providers over the hub: `settingsProvider` (async, from `getSettings`), `statusProvider` (stream of `StatusChanged`), `breakSessionProvider` in the overlay. The Settings screen keeps a local draft exactly as `settings.tsx` does (draft, dirty check by deep equality, Save).

### 3.6 Dependencies

**TABLE 3.4 — Dependencies**

| Package | Use | Note |
|---------|-----|------|
| `flutter_riverpod` | UI state | UI only |
| `pigeon` (dev) | Typed channels | Generated code committed |
| `path_provider` | App-private directory for JSON and logs | Engine and UI |
| `androidx.work:work-runtime-ktx` | Watchdog worker | Kotlin |
| `androidx.core` | `NotificationCompat`, `ContextCompat.registerReceiver` | Kotlin |
| Inter font files | Typography | Copied from `breaktimer-app` (licence: SIL OFL) |
| 10 WAV files | Sounds | Copied from `breaktimer-app` (GPL, R1) |

No notification, audio, overlay or background-service plugins: those concerns are in the Kotlin layer of Table 3.1, kept small and tested on devices.

### 3.7 Portability

`domain/` and `application/` contain no Android code, so an iOS or desktop build later needs only new platform adapters. On iOS a background agent of this kind is not permitted; that is out of scope (Chapter 1.3).
