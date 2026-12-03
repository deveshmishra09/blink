# Measurements (NFR-1, NFR-3, NFR-5)

Release build `35474fb`+, R8 on. Emulator `blink_api36` (Android 16,
arm64, Play image) on an Apple-silicon Mac, 2026-12-03. Emulator numbers
are indicative; the reference devices (NFR-2, T7.3) are still to run.

| NFR | Target | Result | Method |
|---|---|---|---|
| NFR-1 service cold start | first status notification under 1 s | **0.77 s** to `startForeground` with the status notification, **0.94 s** to `Engine ready` | Reboot; logcat from `Start proc … for broadcast BootReceiver` (18:31:14.834) to `Service created` (15.602) and `Engine ready` (15.776) |
| NFR-5 engine memory | under 40 MB resident for engine and isolate | **18.5 MB** heap (native 14.5 MB, Java 4.0 MB); process PSS 71 MB, of which 24 MB is mapped code (`libflutter.so`, `libapp.so`) shared with the UI engine | `dumpsys meminfo` after boot, service only, no activity |
| NFR-3 screen off | no wake-ups attributable to the app; under 1 % battery per 24 h | **No alarms, no wake locks held**; 30 ms CPU per 5 min once settled (90 ms in the first 5 min, including the screen-off save) | `/proc/<pid>/stat` utime + stime across 5 min with the screen off; `dumpsys alarm`, `dumpsys power` |
| App cold start | (no target) | 1.08 s `TotalTime` for MainActivity on a fresh install | `am start -W` |

Notes:

- The engine's only screen-off work is the save on the screen-off event;
  the 1 s ticker and the 2 s keyguard and call poll stop with the screen
  (FR-BG-8). The remaining CPU is VM housekeeping in an awake emulator;
  a real phone in suspend gives it no time, since the app holds no wake
  lock and sets no alarm. WorkManager's 15-minute watchdog is inexact
  and batched by JobScheduler.
- NFR-5's 40 MB is read as engine heap; mapped code is shared with
  MainActivity's engine through the single FlutterEngineGroup.
- Still to do on hardware: battery over 24 h with the screen off
  (`dumpsys batterystats --reset`, then `dumpsys batterystats
  com.devzshx.blink`), and NFR-1 on the slowest reference device.
