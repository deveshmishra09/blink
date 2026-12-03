# Chapter 5
## INTER-PROCESS COMMUNICATION AND PERSISTENCE

### 5.1 IPC Model

Two mechanisms are used, both string-named through `IpcChannel` in `app/types/ipc.ts`:

- **Invoke** (`ipcRenderer.invoke` to `ipcMain.handle`): request and response, always awaited by the renderer. 15 handlers are registered when `ipc.ts` is imported by `index.ts`.
- **Broadcast** (`sendIpc(channel, ...args)`): main to renderer. `sendIpc` iterates `getWindows()` (Settings if open, Sounds, every break window) and calls `webContents.send` on each. There is no addressing; every window receives every broadcast and subscribes only to what it needs.

Two channels are **relayed**: the renderer invokes `SOUND_START_PLAY`, `SOUND_END_PLAY`, `BREAK_START` and `BREAK_END`, and the main process re-broadcasts them so that the hidden Sounds window (for audio) or all break windows (for synchronisation) receive them. The flow is drawn in `diagram-ipc-data-flow.mmd`.

### 5.2 Channel Catalogue

**TABLE 5.1 — Invoke Channels**

| Channel | Preload function | Arguments | Returns | Handler effect | Callers |
|---------|-----------------|-----------|---------|----------------|---------|
| `SETTINGS_GET` | `invokeGetSettings` | — | `Settings` | `getSettings()` (runs migrations, merges defaults) | Settings, Break |
| `SETTINGS_SET` | `invokeSetSettings` | `Settings` | void | `setSettings()` then `buildTray()` (Chapter 4.9) | Settings (Save) |
| `APP_INITIALIZED_GET` | `invokeGetAppInitialized` | — | boolean | read store | Settings |
| `APP_INITIALIZED_SET` | `invokeSetAppInitialized` | — | void | store `appInitialized = true` | Welcome modal |
| `ALLOW_POSTPONE_GET` | `invokeGetAllowPostpone` | — | boolean | `getAllowPostpone()` | Break |
| `BREAK_LENGTH_GET` | `invokeGetBreakLength` | — | seconds | `breakLengthSeconds` | Break (unsynchronised path) |
| `TIME_SINCE_LAST_BREAK_GET` | `invokeGetTimeSinceLastBreak` | — | seconds | `getTimeSinceLastBreak()` | Break strip subtitle |
| `WAS_STARTED_FROM_TRAY_GET` | `invokeWasStartedFromTray` | — | boolean | `startedFromTray` | Break |
| `BREAK_POSTPONE` | `invokeBreakPostpone` | `"snoozed"` or `"skipped"` | void | `postponeBreak(action)` | Break strip |
| `BREAK_START` | `invokeBreakStart` | — | void | `startBreakTracking()`, broadcast `BREAK_START(now + length ms)` | Break strip |
| `BREAK_END` | `invokeBreakEnd` | — | void | broadcast `BREAK_END` | Break |
| `BREAK_WINDOW_RESIZE` | `invokeBreakWindowResize` | — | void | resize the sender's window (Table 6.6) | Break |
| `BREAK_TRACKING_COMPLETE` | `invokeCompleteBreakTracking` | duration ms | void | `completeBreakTracking(ms)` | Break progress |
| `SOUND_START_PLAY` | `invokeStartSound` | `SoundType`, volume (default 1) | void | broadcast `SOUND_START_PLAY` | Break, sound preview in Settings |
| `SOUND_END_PLAY` | `invokeEndSound` | `SoundType`, volume (default 1) | void | broadcast `SOUND_END_PLAY` | Break |

**TABLE 5.2 — Broadcast Channels**

| Channel | Payload | Sent by | Consumed by |
|---------|---------|---------|-------------|
| `BREAK_START` | `breakEndTime` (epoch ms) | `BREAK_START` handler | Break windows: adopt shared end time, leave the strip |
| `BREAK_END` | — | `BREAK_END` handler | Break windows: start closing |
| `SOUND_START_PLAY` | type, volume | Sound handler, or `doBreak` in notification mode | Sounds window: play `<type>_start.wav` |
| `SOUND_END_PLAY` | type, volume | Sound handler | Sounds window: play `<type>_end.wav` |

`IpcChannel.Error` (`"ERROR"`) is declared but never registered or sent.

### 5.3 Security Posture of the Bridge

The renderer runs with context isolation (default in Electron 43) and receives only the functions listed above, so a compromised renderer cannot read files. Two weaknesses exist: `processEnv` exposes the whole environment of the main process to every renderer, and `SETTINGS_SET` accepts any object without validation. Neither matters on Android, where the equivalent bridge is typed (PRD Chapter 3), but the port must validate settings on write.

### 5.4 Persistence

`electron-store` writes a JSON file `config.json` in the user-data folder (Linux `~/.config/BreakTimer`, macOS `~/Library/Application Support/BreakTimer`, Windows `%APPDATA%\BreakTimer`). Deleting the folder is the documented hard reset.

**TABLE 5.3 — Store Keys**

| Key | Type | Default | Written by |
|-----|------|---------|-----------|
| `settings` | `Settings` | `defaultSettings` | `setSettings`, migrations |
| `appInitialized` | boolean | false | welcome modal |
| `settingsVersion` | number | 0 | migrations |
| `disableEndTime` | epoch ms or null | null | tray disable and enable, disable timeout |

The full `Settings` schema with defaults is drawn in `diagram-persistence-model.mmd` and listed field by field in PRD Chapter 5. Enum values are stored as their string values (`"POPUP"`, `"GONG"`, `"TIME_TO_NEXT_BREAK"`), durations as integer seconds, working-hour bounds as minutes after midnight, colours as `#rrggbb`, volume and opacity as fractions.

### 5.5 Read Path and Migrations

`getSettings()` runs `migrateSettings(store.get("settings"))` and returns `Object.assign({}, defaultSettings, migrated)`. The merge is shallow: a field missing from disk gets its default (this is how new settings appear for existing users), but a partially missing nested `WorkingHours` object is not repaired.

**TABLE 5.4 — Schema Migrations**

| Version | Detects | Transformation |
|---------|---------|----------------|
| 1 | `workingHoursMonday` is a boolean | Convert `workingHoursFrom` and `workingHoursTo` (Date strings) into one `{fromMinutes, toMinutes}` range; each day becomes `{enabled: <old boolean>, ranges: [range]}`; delete the old keys |
| 2 | `breakFrequency` present and `breakFrequencySeconds` absent | Convert Date-encoded `breakFrequency`, `breakLength`, `postponeLength`, `idleResetLength` into seconds from their hour, minute and second components; delete the old keys |

Pending migrations (version above `settingsVersion`) run in order. A migration that throws is logged and stops the chain; the partially migrated settings and the last successful version are still saved. A fresh install starts at version 0, both migrations find nothing to do, and the version becomes 2 on the first read.

### 5.6 Write Path

`setSettings(settings, resetBreaks = true)` persists the whole object (no merge, no validation) and applies side effects (Chapter 4.9). All writers pass `resetBreaks = true`; the only caller of `false`, `store.setBreaksEnabled`, is never called.

### 5.7 What Is Not Persisted

The scheduler state of Table 4.1 (next break time, snooze count, time since last break, idle markers) lives only in memory. A restart always begins a fresh interval and a zero "time since last break". This is intentional on desktop, where restarts are rare. On Android, where the OS can kill and restart the process at any time, the PRD adds a runtime snapshot so that a process restart is not mistaken for a new session (PRD Chapter 4.6).
