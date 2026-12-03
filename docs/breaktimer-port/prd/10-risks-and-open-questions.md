# Chapter 10
## RISKS, DECISIONS AND OPEN QUESTIONS

### 10.1 Risks

**TABLE 10.1 — Risk Register**

| ID | Risk | Likelihood | Impact | Mitigation |
|----|------|-----------|--------|-----------|
| R1 | **Licence.** BreakTimer is GPL-3.0-or-later. Porting its behaviour from reading the code, copying its strings and bundling its WAV files makes `blink` a derivative work | certain if assets and strings are copied | High: distribution must be GPL-3.0-or-later with source available | Decide in M0: adopt GPL-3.0-or-later for `blink` with attribution (recommended), or replace the sounds and rewrite strings and keep a clean-room separation, which is impractical given this study |
| R2 | Google Play rejects the `specialUse` foreground service justification | Medium | High: no reliable background on Play | Clear justification text in M7; fall back to distribution outside Play (F-Droid suits GPL) if rejected |
| R3 | OEM battery managers kill the service despite the FGS | High on some brands | Medium: missed breaks until next launch | Watchdog, restore from `runtime.json`, OEM guidance (FR-BG-20), "Blink stopped" notice |
| R4 | Google Play policy on `SYSTEM_ALERT_WINDOW` | Low to medium | High for popup mode | Overlay is a core, user-initiated feature; fallback path (FR-ENG-17) keeps the app useful without it |
| R5 | A headless Flutter engine adds memory and start time | Low | Low | NFR-1 and NFR-5 measured in M3; Kotlin-only engine (option A) is the fallback design |
| R6 | Users expect touch-idle detection (watching a video counts as active) | Medium | Low | Helper text (Table 6.2); decision D3 revisited after feedback |
| R7 | Overlay hidden by the system on some screens, or by other overlays | Low | Low | Accepted; break still ends on time |

### 10.2 Decisions Taken in this PRD

**TABLE 10.2 — Decision Log**

| ID | Decision | Alternatives rejected | Why |
|----|----------|----------------------|-----|
| D1 | Dart engine in a headless engine inside a `specialUse` FGS | Kotlin engine; engine in the UI isolate; `flutter_background_service` | One implementation, testable, correct lifetime (Chapter 3.3) |
| D2 | Tick only while the screen is on; no alarms or wake locks | 1 s ticks with a wake lock; exact alarms | Same outcomes (Table 4.2), no battery cost, no exact-alarm permission |
| D3 | No accessibility- or usage-stats-based idle detection in the first release | Accessibility service (touch events); `UsageStatsManager` | Accessibility use for this purpose is unlikely to pass Play review and is invasive; usage stats cannot report touch idleness |
| D4 | Keep desktop rule that lock and sleep count even with Smart Breaks off | Make the switch disable screen-off resets | Parity (E6, E7); the switch still controls the notice |
| D5 | Fix the defects listed in Table 9 G9; preserve all other quirks | Copy everything verbatim | Parity of intent, not of bugs |
| D6 | Persist runtime state within a boot | Desktop behaviour (fresh on each start) | Android restarts processes without user action |
| D7 | Existing `blink` prototype is removed on the branch, not studied or reused | Refactor the prototype | User decision, 2026-12-03 |
| D8 | Native Kotlin for notifications, overlay and sound instead of plugins | `flutter_local_notifications`, `flutter_overlay_window`, `audioplayers` | Precise control of flags, channels and lifecycle; fewer moving parts |
| D9 | Branch `feat/breaktimer-android-v1` | `feat/breaktimer-port`, `release/*` | `feat/` because it is development work, not a release-stabilisation branch; names the product and the first Play release |
| D10 | Track work in a GitHub Project (Status: Todo, In Progress, Done) over issues in `deveshmishra09/blink` | Draft items only; a TODO file | Issues link to commits and pull requests and close automatically; see Chapter 11 |

### 10.3 Open Questions (need the user's answer before or during implementation)

**TABLE 10.3 — Open Questions**

| ID | Question | Needed by | Recommended answer |
|----|----------|-----------|--------------------|
| Q1 | Licence for `blink` (R1) | M0 | **Resolved 2026-12-03:** derivative work, GPL-3.0-or-later with BreakTimer attribution |
| Q2 | Distribution channel: Google Play, F-Droid, or direct APK | M7 | Play plus F-Droid; F-Droid as fallback if R2 occurs |
| Q3 | Application id and package name | M0 | **Resolved 2026-12-03:** `com.devzshx.blink` |
| Q4 | Should a phone call in progress suppress or close a break overlay? Desktop has no analogue | M5 | Recommended in FR-ENG-22 to FR-ENG-26: defer breaks during calls, drop the strip and re-offer it after the call, pause a running break and resume it after the call; awaiting user confirmation |
| Q5 | Sound behaviour in silent, vibrate and Do Not Disturb modes | M5 | **Resolved 2026-12-03:** user setting `playSoundsWhenSilenced`, default off (FR-SND-2) |
| Q6 | Add a prompt for unsaved Settings changes (E21) | M4 | Keep desktop behaviour (no prompt) for parity |
| Q7 | Multi-display overlays (FR-OVL-10) in the first release | M5 | Defer |
| Q8 | Validate a 0-second postpone length (E2) in the UI | M4 | Keep desktop behaviour for parity |
