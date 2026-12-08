# Device test run: Samsung S23 Ultra, 2026-12-08

- Phone: Samsung Galaxy S23 Ultra (SM-S918B), Android 17, One UI 9, 720×1544
  display resolution, adb serial `RZCW20B6JNZ`.
- Build: release APK (R8 on) from `571f4c5`, then `b9326cb` for the fix below.
- Battery state at start: optimised (not on the power allowlist), standby
  bucket 10 (active), `RUN_ANY_IN_BACKGROUND: allow`.
- How: `scripts/device-checks.sh` (see `docs/testing.md`) plus taps over
  adb for the Settings checks. `svc power stayon usb` kept the screen on.

## Results

| # | Check | Steps | Result |
|---|---|---|---|
| 1 | Close | Settings › Close | PASS. Launcher in front; service still running (1 ServiceRecord), same process. |
| 2 | Stop Blink | Settings › Stop Blink › sheet › Stop | PASS ×3. Sheet "Stop Blink?" with Cancel / Stop. Stop closes the app at the first tap and the service stops (0 ServiceRecords), still stopped 8 s later; log `BlinkService: Service destroyed`. |
| 3 | Recents › Close all | App open, Recents, Close all, wait 35 s | PASS. Same pid (30499), service running, status notification kept. |
| 4 | Device care › Memory › Clean now | "Clean now (+2.3 GB)", wait 36 s | PASS. Same pid, service running. Device care showed no "Optimise now" button (score already "Great"), so the memory clean stood in for it. |
| 5 | Crash restart | `am crash`, wait | PASS. `Scheduling restart of crashed service … in 1000ms`; service and engine back in about 1.2 s. |
| 6 | Battery Restricted + crash (before fix) | Standby bucket `restricted`, `RUN_ANY_IN_BACKGROUND ignore`, `am crash` | **FAIL.** Restart happened, but `Service.startForeground() not allowed due to bg restriction`; the service ran as a plain background service and was stopped after 60 s, `Stopping service due to app idle`. No notice: breaks ended silently. |
| 7 | Battery Restricted + crash (after fix, `b9326cb`) | Same as 6 | PASS. Log `Foreground start refused: battery use is Restricted`; service stops at once; notice "Blink stopped · Battery use is Restricted for Blink. Tap to resume, then allow it." Posted once. |
| 8 | Notice tap while Restricted | Tap the notice | PASS. Blink opens, service starts in the foreground and runs while the app is open. |
| 9 | Restricted, app left | Home key after 8, wait 70–90 s | Android stops the service about 90 s after the screen closes (`Stopping service due to app idle`), even though it was started in the foreground. Nothing an app can do; the fix is to tell the user (Home "Allow battery use", onboarding blocks Continue, Permissions counts it, the notice on stop). |
| 10 | Home warning | Restricted, open Blink | PASS. "Allow battery use" replaces the main action; tap shows the "Battery is Restricted" toast, then opens Blink's App info page (`InstalledAppDetails`), where Battery › Unrestricted is. |

Settings were put back afterwards: bucket `active`, `RUN_ANY_IN_BACKGROUND
allow`, `svc power stayon false`.

## Not covered this run

- Battery › background usage limits › "Sleeping apps" (not "deep"): it
  limits background work but, unlike Restricted, does not stop a foreground
  service; to check on a long run.
- The 15-minute watchdog after a kill without a restart (needs a kill that
  Android does not follow with a sticky restart).
- 24 h battery cost with the screen off (`docs/measurements.md`).
