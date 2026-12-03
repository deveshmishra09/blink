# Chapter 2
## SYSTEM ARCHITECTURE AND LAYER BOUNDARIES

### 2.1 Architectural Overview

BreakTimer follows Electron's two-tier model with a strict ownership rule: **the main process owns all state, all timing and all OS integration; renderer processes only render and forward user intent.** No renderer computes when a break happens; the break windows only run cosmetic countdowns, and even those are synchronised to an end time issued by the main process.

**TABLE 2.1 — Architectural Layers**

| Layer | Folder | Responsibility |
|-------|--------|----------------|
| Shared types | `app/types` | `Settings` schema and defaults, enums, `IpcChannel` names, `BreakTime` |
| Main process: orchestration | `app/main/index.ts` | Single-instance lock, app events, first run, boot sequence, auto-update |
| Main process: domain | `app/main/lib/breaks.ts` | Scheduler state machine, idle and lock detection, working hours, break tracking |
| Main process: infrastructure | `app/main/lib/{store,auto-launch,notifications,windows,tray,ipc}.ts` | Persistence, login item, notifications, window management, tray, IPC handlers |
| Bridge | `app/renderer/preload.js`, `app/global.d.ts` | `contextBridge` API `ipcRenderer`, plus `processEnv` and `processPlatform` |
| Renderer: views | `app/renderer/components` | Settings, break and sounds pages, shadcn/ui primitives |
| Assets | `app/renderer/public`, `resources` | Fonts, 10 WAV files, app and tray icons |

The structure is drawn in `diagram-system-architecture.mmd`; the main process internals in `diagram-main-process-layer.mmd`; the renderer tree in `diagram-renderer-layer.mmd`.

### 2.2 Main Process Modules

**TABLE 2.2 — Main Process Modules**

| Module | Lines | Exposes | Depends on |
|--------|-------|---------|-----------|
| `index.ts` | 153 | (side effects only) | auto-launch, breaks, ipc, notifications, store, tray, windows, electron-updater |
| `breaks.ts` | 446 | `initBreaks`, `scheduleNextBreak`, `postponeBreak`, `endPopupBreak`, `startBreakNow`, `checkIdle`, `checkInWorkingHours`, `getBreakTime`, `isHavingBreak`, `getAllowPostpone`, `getBreakLengthSeconds`, `getTimeSinceLastBreak`, `getTimeSinceLastCompletedBreak`, `startBreakTracking`, `completeBreakTracking`, `resetTimeSinceLastBreak`, `wasStartedFromTray` | ipc (`sendIpc`), notifications, store, tray (`buildTray`), windows (`createBreakWindows`) |
| `store.ts` | 197 | `getSettings`, `setSettings`, `getAppInitialized`, `setAppInitialized`, `setBreaksEnabled` (unused), `getDisableEndTime`, `setDisableEndTime` | auto-launch, breaks (`initBreaks`, `resetTimeSinceLastBreak`) |
| `tray.ts` | 318 | `buildTray`, `initTray` | breaks, store, windows |
| `windows.ts` | 185 | `createSettingsWindow`, `createSoundsWindow`, `createBreakWindows`, `closeBreakWindows`, `getWindows` | breaks (`endPopupBreak`), store |
| `ipc.ts` | 152 | `sendIpc` plus 15 `ipcMain.handle` registrations at import time | breaks, store, tray, windows |
| `notifications.ts` | 37 | `showNotification(title, body, onClick?, forceClose = true)` | electron `Notification` |
| `auto-launch.ts` | 19 | `setAutoLauch(boolean)` (sic) | `auto-launch` package |

The modules form a **dependency cycle** (`breaks` to `tray` to `breaks`, `breaks` to `windows` to `breaks`, `store` to `breaks` to `store`). It works because every cross-call happens at run time, after all modules have loaded. The port should break the cycle with an event or callback interface (see PRD Chapter 3).

### 2.3 Renderer Topology

A single Vite bundle is loaded into every `BrowserWindow`. `main.tsx` mounts `Main`, which reads `location.search` and renders one page:

**TABLE 2.3 — Window Inventory**

| Window | URL | Created | Shape | Notes |
|--------|-----|---------|-------|-------|
| Settings | `?page=settings` | first run, tray Settings, `second-instance`, macOS `activate` | 580 x 625 (Windows 580 x 665), min size equal, menu bar auto-hidden | Reused if already open (`show()`); F12 or Ctrl+Shift+I toggles DevTools |
| Sounds | `?page=sounds` | once at boot | hidden, `skipTaskbar` | Exists only to play audio with Howler; never shown |
| Break | `?page=break&windowId=N` | each popup break, one per display from `screen.getAllDisplays()` | Starts as a strip, then resized (Table 6.6) | Frameless, transparent, no shadow, not resizable, `focusable: false`, always on top, visible on all workspaces and over full-screen apps |

In development the URL base is `http://localhost:1212/`; in production `file://.../dist/renderer/index.html`.

### 2.4 Bridge Contract

`preload.js` runs with context isolation and exposes three globals:

- `ipcRenderer`: 15 `invoke*` functions and 4 `on*` subscriptions (full list in Chapter 5).
- `processEnv`: a copy of `process.env`; the renderer uses only `processEnv.SNAP` to hide the System tab inside the Snap package.
- `processPlatform`: `process.platform`; used to show the Menu Bar Text card only on `darwin`.

Renderers have no Node access. The bridge is the only path to state, which is what makes the main process the single source of truth.

### 2.5 Ownership of Time

Three independent clocks exist, and the port must keep their roles separate:

**TABLE 2.4 — Timers in the System**

| Timer | Owner | Period | Purpose |
|-------|-------|--------|---------|
| Scheduler tick | `breaks.ts` `setInterval` | 1000 ms | All scheduling decisions (Chapter 4) |
| Tray refresh | `tray.ts` `setInterval` | 5000 ms | Disable-timeout expiry; rebuild menu when the minute or text changes |
| Strip countdown | `break-notification.tsx` `setTimeout` chain | 100 ms | Grace and countdown phase display, countdown-over trigger |
| Break progress | `break-progress.tsx` `setTimeout` chain | 50 ms | Remaining time, progress bar, end-of-break trigger |
| Window close delay | `break.tsx` | 500 ms one-shot | Lets the exit animation finish before `window.close()` |
| Init delay | `break.tsx` | 1000 ms one-shot | Workaround for incorrect first paint (marked `FIXME` in code) |
| Notification auto-close | `notifications.ts` | 5000 ms one-shot | Closes notifications on Windows and Linux |

The two renderer chains are display-only, with one exception each: the primary window's countdown-over triggers `BREAK_START`, and any window's progress chain reaching the end triggers completion tracking and `BREAK_END`.

### 2.6 Architectural Principles to Preserve

1. **Single writer.** Only the main process writes settings and runtime state; views receive copies.
2. **Event broadcast to all views.** `sendIpc` sends every event to every window, and windows ignore what they do not need. Multi-display synchronisation depends on this.
3. **Pure functions at the core.** `checkInWorkingHoursAt(now, settings)` is already pure; the rest of the tick is not, but its decisions depend only on `(state, settings, now, idleState)`. The port turns this into an explicit reducer.
4. **Settings read on every tick.** There is no cached copy in the scheduler, so a saved setting is effective on the next tick. Saving also calls `initBreaks`, which restarts the interval countdown.
