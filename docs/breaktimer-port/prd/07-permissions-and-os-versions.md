# Chapter 7
## PERMISSIONS AND ANDROID VERSION MATRIX

### 7.1 Build Targets

| Setting | Value | Reason |
|---------|-------|--------|
| `minSdk` | 26 (Android 8.0) | `TYPE_APPLICATION_OVERLAY`, notification channels and `startForegroundService` all exist from 26; avoids the deprecated `TYPE_PHONE` path |
| `targetSdk` | 37 (Android 17) | Latest stable at the time of writing (raised from 36 during M3, 2026-12-03); Android 17 behaviour changes are verified on an API 37 image in M7 |
| `compileSdk` | 37 | Required by `androidx.core` 1.19 |

### 7.2 Manifest

**TABLE 7.1 — Permissions**

| Permission | Protection | Needed for | Requested how |
|------------|-----------|-----------|---------------|
| `FOREGROUND_SERVICE` | normal | `BreakService` | manifest only |
| `FOREGROUND_SERVICE_SPECIAL_USE` | normal (API 34+) | `specialUse` type | manifest only |
| `RECEIVE_BOOT_COMPLETED` | normal | Start at boot | manifest only |
| `POST_NOTIFICATIONS` | runtime (API 33+) | Status, break and notice notifications | onboarding dialog |
| `SYSTEM_ALERT_WINDOW` | special app access | Strip and break overlays | `ACTION_MANAGE_OVERLAY_PERMISSION` |
| `com.devzshx.blink.permission.CONTROL` (own) | signature | Protects the enable and disable intents | declared, not requested |

Not used, by decision: `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM` (no alarms, FR-BG-9), `USE_FULL_SCREEN_INTENT` (restricted on Android 14 and later to calling and alarm apps; the overlay is the primary path), `WAKE_LOCK`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (Play policy), `PACKAGE_USAGE_STATS` and `BIND_ACCESSIBILITY_SERVICE` (Chapter 10, D3), `READ_PHONE_STATE`.

**TABLE 7.2 — Components**

| Component | Declaration |
|-----------|-------------|
| `MainActivity` | exported launcher activity, `launchMode="singleTask"` |
| `BreakActivity` | not exported; used only by the fallback (FR-ENG-17) |
| `BreakService` | not exported, `foregroundServiceType="specialUse"`, property `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` |
| `BootReceiver` | exported (system broadcasts), actions `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` |
| `ControlReceiver` | exported with `android:permission="com.devzshx.blink.permission.CONTROL"`; actions `ENABLE`, `DISABLE` |
| `BreaksTileService` | `BIND_QUICK_SETTINGS_TILE`, `ACTIVE_TILE` metadata |
| `ScreenStateMonitor` | registered at run time with `ContextCompat.registerReceiver(..., RECEIVER_NOT_EXPORTED)` for `SCREEN_ON`, `SCREEN_OFF`, `USER_PRESENT`, `TIME_SET`, `TIMEZONE_CHANGED` (protected system broadcasts are still delivered) |
| Shortcuts | `res/xml/shortcuts.xml` (static) |

### 7.3 Version Matrix

**TABLE 7.3 — Behaviour by Android Version**

| Version (API) | Change that matters | Handling |
|---------------|--------------------|----------|
| 8.0 (26) | Background service limits; `startForegroundService` with a deadline; `TYPE_APPLICATION_OVERLAY`; channels; implicit broadcasts not delivered to manifest receivers | FGS from the start; overlay type 2038; channels created at service start; screen broadcasts registered at run time |
| 9 (28) | `FOREGROUND_SERVICE` permission required | declared |
| 10 (29) | Background activity launch restrictions | No activity is launched from the background; overlays need none; `BreakActivity` is opened only from a notification tap |
| 11 (30) | `ACTION_MANAGE_OVERLAY_PERMISSION` opens the list of apps, not the app's own page | Onboarding text tells the user to find "Blink" in the list |
| 12 (31) | Foreground services cannot start from the background except listed cases; untrusted touches: touches do not pass through overlays above 0.8 opacity; overlays hidden on some system screens | Start paths of Table 4.1; the strip uses `FLAG_NOT_TOUCH_MODAL` so outside touches reach the app; the backdrop intentionally blocks touches |
| 13 (33) | `POST_NOTIFICATIONS` runtime permission; FGS notifications can be hidden if denied | Onboarding request; FR-BG-17 |
| 14 (34) | FGS type mandatory with matching permission; users can dismiss FGS notifications; Task Manager can stop apps; full-screen intents restricted; exact alarms denied by default; run-time receivers must state exported flag | `specialUse` (FR-BG-1); re-post (FR-BG-17); FR-BG-19; not used; not used; `RECEIVER_NOT_EXPORTED` |
| 15 (35) | `BOOT_COMPLETED` cannot start `dataSync`, `camera`, `mediaPlayback`, `phoneCall`, `mediaProjection`, `microphone` FGS; the overlay exemption for background FGS starts needs a visible overlay; `dataSync` 6 h limit; edge-to-edge enforced | `specialUse` is allowed from boot; FR-BG-7; not used; Settings and overlay draw edge to edge with insets |
| 16 (36) | Jobs, including WorkManager, running while an FGS runs follow job runtime quotas; large-screen orientation and resizability restrictions ignored | Watchdog work is a few milliseconds; layouts are responsive (FR-UI-6) |

### 7.4 Permission States at Run Time

**FR-PERM-1** (must) The engine is told about permission state (notification, overlay, battery exemption) on service start and on every `MainActivity` resume, and adapts: popup breaks fall back to notifications without the overlay permission (FR-ENG-17); notification-only surfaces fall back to the tile and Home without notification permission.

**FR-PERM-2** (must) Revoking the overlay permission during a break (Settings app) removes the overlay; the engine treats it as `OverlayClosed` and applies `endPopupBreak`.

**FR-PERM-3** (must) No permission dialog is shown outside onboarding and the Fix buttons; the app never nags.
