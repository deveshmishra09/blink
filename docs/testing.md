# Testing Blink

Three layers, from fastest to slowest. Run the first on every change; the
second when a screen's look changes; the third before a release and after
any change to the service, the watchdog or notifications.

## 1. Unit and widget tests (`flutter test`)

`scripts/check.sh` runs everything a commit must pass: format, analyze,
`flutter test`, and the Android lint and unit tests.

```bash
flutter test                         # all Dart tests, about 15 s
flutter test test/domain             # one folder
flutter test --plain-name "Stop Blink"   # one test by name
```

| Folder | What it covers |
|---|---|
| `test/domain/` | The pure break logic, no Flutter: the engine's state machine (`break_engine_test`), screen-time counting and locks (`lock_cycle_and_inputs_test`), working hours, status text, settings parsing and defaults, migrations, the onboarding rhythm sample. `engine_harness.dart` drives the engine with a fake clock. |
| `test/application/` | The engine driver and command layer that sit between the domain and the platform: ticker, saving, Quit/Stop, logging, the settings repository. |
| `test/platform/` | The mapping between Dart and the Pigeon messages (`engine_platform_test`). |
| `test/presentation/` | Widget tests of every screen, through `FakeBridge` (`fake_bridge.dart`), which records each call the UI makes (`bridge.calls`) and holds settings, status and permissions in memory. `reveal()` there scrolls a lazy list until a row exists. |
| `test/golden/` | Screenshot (golden) tests, see below. |
| `test/support/` | Shared fixtures. `desktopHours` is the old Mon–Fri 9–18 schedule many engine tests were written against (the app's default is now 09:00–21:00 every day). |

Test names start with the requirement they check where there is one
(`FR-BG-18 Stop Blink asks first`, `D02 …`, `A46 …`): the IDs come from the
PRD in `breaktimer-app/docs/prd/` and the parity checklist.

Things that trip tests up:

- Text that appears twice (a title and a toast) needs `findsWidgets` or a
  narrower finder.
- Rows below the fold are not built: `await reveal(tester, find.text(…))`
  before tapping.
- The break overlay lays out in design units (`DesignScale`), not view
  pixels: size test windows with that in mind (see the breathing-cue test
  in `overlay_test.dart`).
- Animations are off in tests, so animated copy shows its still form
  (the breathing cue reads "Breathe", not "Breathe in").

## 2. Golden tests (`test/golden/`)

Every main screen in light and dark, the onboarding steps, the break strip
and break card, rendered with the real Urbanist font and Material icons.
Goldens are pixel comparisons with a 0.5 % tolerance and are
platform-sensitive: generate and check them on macOS only.

```bash
flutter test test/golden                    # compare
flutter test test/golden --update-goldens   # accept the new look
```

After `--update-goldens`, open the changed PNGs in `test/golden/goldens/`
and look at them before committing: an unexpected change is a bug. A
failing run writes diffs to `test/golden/failures/` (not committed; delete
it after looking).

## 3. Device checks (`scripts/device-checks.sh`)

What phones do to background apps cannot be unit-tested. The script drives
a connected phone or emulator over adb and prints PASS or FAIL per check,
putting the phone's settings back afterwards.

```bash
export ANDROID_SERIAL=<id from adb devices>   # if more than one device
scripts/device-checks.sh status       # pid, service, battery state
scripts/device-checks.sh recents      # Recents > Close all
scripts/device-checks.sh clean        # Samsung Device care > Memory > Clean now
scripts/device-checks.sh crash        # process crash, sticky restart
scripts/device-checks.sh restricted   # battery Restricted, crash: must notify
scripts/device-checks.sh all
```

Before running: install a release build (`flutter build apk --release`,
`adb install -r build/app/outputs/flutter-apk/app-release.apk`), finish
onboarding, unlock the phone. `recents` and `clean` close the phone's other
apps too.

What each check expects, and why:

| Check | Expected | Why it matters |
|---|---|---|
| recents | Same process, service running 30 s later | A foreground service survives a swipe from Recents; if it does not, the phone's vendor is killing it. |
| clean | Same, after Device care's memory clean | Samsung's cleaner skips foreground services. |
| crash | Service back within seconds | `START_STICKY` restart after a crash or a low-memory kill. |
| restricted | Service stopped, "Blink stopped · Battery use is Restricted…" notice | With battery Restricted Android refuses the foreground start from the background without an error. Blink detects it (`BreakService.backgroundStartRefused`) and says so instead of dying silently. Home and Permissions also warn ("Allow battery use"). |

Checks still done by hand:

- **Close / Stop Blink** (Settings): Close leaves the service running and
  the launcher in front; Stop Blink asks, then stops the service at the
  first try (`adb shell dumpsys activity services com.devzshx.blink` shows
  no ServiceRecord).
- **Status notification swipe** (Android 14+): swiped away, it stays away
  until Blink is opened again.
- **Watchdog**: the 15-minute WorkManager job restarts a killed service, or
  posts "Blink stopped" when Android refuses. Hard to force without root;
  see issue #32 for the emulator runs.

### Home-screen widgets (by hand, emulator or a spare phone)

Debug builds add a hook to place a widget without dragging it from the
launcher (the launcher still asks to confirm):

```bash
adb shell am start -n com.devzshx.blink/.MainActivity --es debugPinWidget NEXT
# NEXT, MASCOT, BAR, QUIET, TOGGLE or DAY; then tap "Add to home screen"
```

Check, for each widget:

- Counting: minutes go down once a minute; A's arc grows.
- Buttons work without opening Blink: Start now (A, B, C), pause 1 hour
  (C), 30 min / 1 hour / today (D), on/off (E), Off today / Turn on (F).
  Every widget changes together.
- Paused, Off today, outside working hours and a break in progress each
  read right (see test/domain/widget_model_test.dart for the words).
- Stop Blink: every widget says Blink stopped · Tap to open; Open brings
  the service back and the widgets refresh.
- Resize each one (touch and hold, drag the handles): 1×1, one row (4×1),
  2×2 and 4×2 each get their own layout.
- Blink's Theme Light / Dark / Device and the Highlight colour redraw them
  at once; Device follows the phone's dark mode.
- Settings › Home screen widgets: the sheet lists all six, marks the ones
  placed, and the one tapped goes to the launcher's dialog; after Add,
  Blink shows Widget added. Check portrait and landscape.

Use the emulator for these: adding widgets rearranges a real phone's home
screen.

### Results

Full logs and steps per run: `docs/device-tests/`.

| Date | Phone | Android | recents | clean | crash | restricted | Close/Stop |
|---|---|---|---|---|---|---|---|
| 2026-12-08 | Samsung S23 Ultra (SM-S918B) | 17, One UI 9 | PASS | PASS | PASS | PASS (after fix) | PASS ×3 |

Widgets: 2026-12-09, emulator `blink_api36` (Android 16, Pixel launcher):
all six placed, every button, paused / off today / outside hours / break /
stopped states, resizing to each layout, light and dark, the widget sheet
in portrait and landscape with the Widget added confirmation: PASS.

Found on the S23: before the fix, a Restricted app's restart ran as a
plain background service and Android stopped it "due to app idle" about
60–90 s later with no notice. Even started from the open app, a Restricted
Blink is stopped about 90 s after its screen closes, so Restricted now
blocks onboarding's Continue and shows on Home.

## Measuring

Start-up time, memory and screen-off cost: `docs/measurements.md`.
